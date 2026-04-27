"""
Central console logging: levels, Colorama (Windows-friendly ANSI), and third-party noise control.

``configure_logging()`` is invoked once from ``main`` before the rest of the app imports
that use ``logging.getLogger(__name__)``.
"""

from __future__ import annotations

import logging
import os
import sys
from typing import Optional

from colorama import Fore, Style, init as colorama_init


def _use_color() -> bool:
    if os.environ.get("NO_COLOR", "").strip():
        return False
    if os.environ.get("FORCE_COLOR", "").strip():
        return True
    return sys.stderr.isatty()


class _ColorFormatter(logging.Formatter):
    _COLORS = {
        logging.DEBUG: Fore.CYAN,
        logging.INFO: Fore.GREEN,
        logging.WARNING: Fore.YELLOW,
        logging.ERROR: Fore.RED,
        logging.CRITICAL: Fore.RED + Style.BRIGHT,
    }

    def format(self, record: logging.LogRecord) -> str:
        saved = record.levelname
        try:
            color = self._COLORS.get(record.levelno, "")
            if color:
                record.levelname = f"{color}{saved:8}{Style.RESET_ALL}"
            return super().format(record)
        finally:
            record.levelname = saved


def configure_logging(
    *,
    level: str = "INFO",
    debug: bool = False,
    log_sqlalchemy_engine: bool = False,
    use_color: Optional[bool] = None,
) -> None:
    root = logging.getLogger()
    root.handlers.clear()

    use_c = _use_color() if use_color is None else use_color
    if use_c:
        colorama_init(autoreset=True)

    name = (level or "INFO").strip().upper()
    try:
        numeric = logging.getLevelNamesMapping().get(name, logging.INFO)
    except AttributeError:
        numeric = getattr(logging, name, logging.INFO) if name in (
            "DEBUG", "INFO", "WARNING", "ERROR", "CRITICAL", "NOTSET"
        ) else logging.INFO

    fmt = "%(asctime)s %(levelname)s %(name)s %(message)s"
    datefmt = "%Y-%m-%d %H:%M:%S"
    handler = logging.StreamHandler(sys.stderr)
    if use_c:
        handler.setFormatter(_ColorFormatter(fmt, datefmt=datefmt))
    else:
        handler.setFormatter(logging.Formatter(fmt, datefmt=datefmt))

    root.addHandler(handler)
    root.setLevel(numeric)
    logging.getLogger("app").setLevel(numeric)

    # HTTP server / client noise
    logging.getLogger("uvicorn").setLevel(logging.INFO if debug else logging.WARNING)
    logging.getLogger("uvicorn.error").setLevel(logging.INFO)
    logging.getLogger("uvicorn.access").setLevel(logging.INFO if debug else logging.WARNING)
    logging.getLogger("httpx").setLevel(logging.DEBUG if debug else logging.WARNING)
    logging.getLogger("httpcore").setLevel(logging.DEBUG if debug else logging.WARNING)
    logging.getLogger("hpack").setLevel(logging.WARNING)
    logging.getLogger("asyncio").setLevel(logging.WARNING)
    logging.getLogger("openai").setLevel(logging.INFO if debug else logging.WARNING)
    logging.getLogger("mcp").setLevel(logging.INFO if debug else logging.WARNING)
    if numeric == logging.DEBUG:
        logging.getLogger("langgraph").setLevel(logging.DEBUG)
    else:
        logging.getLogger("langgraph").setLevel(logging.WARNING)

    if log_sqlalchemy_engine:
        logging.getLogger("sqlalchemy.engine").setLevel(logging.INFO)
    else:
        logging.getLogger("sqlalchemy.engine").setLevel(logging.WARNING)
        logging.getLogger("sqlalchemy.pool").setLevel(logging.WARNING)
        logging.getLogger("sqlalchemy.dialects").setLevel(logging.WARNING)
        if not debug:
            logging.getLogger("sqlalchemy.orm").setLevel(logging.WARNING)

    if not debug:
        logging.getLogger("alembic").setLevel(logging.WARNING)

    _drop_sqlalchemy_default_handlers()


def _drop_sqlalchemy_default_handlers() -> None:
    """SQLAlchemy may attach a :class:`logging.StreamHandler` when ``echo`` is True on an
    engine. Those messages also propagate to the root logger, so every line appears twice.
    Keep a single path (root / ``configure_logging``) by dropping instance-level handlers.
    """
    for name in (
        "sqlalchemy.engine",
        "sqlalchemy.engine.Engine",
    ):
        lg = logging.getLogger(name)
        lg.handlers.clear()
        if not lg.propagate:
            lg.propagate = True
