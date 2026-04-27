# Multi-stage: Next.js static export + FastAPI (same pattern as course templates).
# Build from repo root: docker build -t personal-ai-agent .

# --- Frontend: emits frontend/out (STATIC_EXPORT=1 is set in package.json "build" script)
FROM node:20-bookworm-slim AS frontend-build
WORKDIR /frontend
RUN corepack enable
COPY frontend/package.json frontend/yarn.lock ./
RUN yarn install --frozen-lockfile
COPY frontend/ ./
RUN yarn build

# --- Backend + static UI
FROM python:3.12-slim-bookworm
WORKDIR /app

RUN apt-get update \
  && apt-get install -y --no-install-recommends curl ca-certificates \
  && rm -rf /var/lib/apt/lists/* \
  && pip install --no-cache-dir uv

# README.md required by pyproject [project] readme before hatchling runs during uv sync
COPY backend/pyproject.toml backend/uv.lock backend/README.md ./
RUN uv sync --frozen --no-dev

COPY backend/ ./
COPY --from=frontend-build /frontend/out ./static

ENV PYTHONUNBUFFERED=1
# Cloud Run sets PORT; default matches Artifact Registry / Terraform container_port.
EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=10s --start-period=90s --retries=3 \
  CMD sh -c 'curl -fsS "http://127.0.0.1:${PORT:-8000}/health" || exit 1'

CMD ["sh", "-c", "exec uv run uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000}"]
