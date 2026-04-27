# Technology Stack Document
## Personal AI Agent - Multi-Agent System

---

## Document Control

| Version | Date | Author | Status |
|---------|------|--------|--------|
| 1.0 | 2026-04-21 | System Architect | Final |

---

## 1. Executive Summary

This document defines the complete technology stack for the **Personal AI Agent** - a multi-agent system that processes natural language commands and executes workflows across GitHub, Notion, Google Calendar, and Gmail.

### 1.1 Stack Overview

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              PRESENTATION LAYER                              │
│  ┌─────────────────────────────────────────────────────────────────────┐    │
│  │                    Next.js 14.2 (React 18)                          │    │
│  │         Tailwind CSS · Google Sign-In · Server Components            │    │
│  └─────────────────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────────────────┘
                                      │
                                      ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                               API GATEWAY                                    │
│  ┌─────────────────────────────────────────────────────────────────────┐    │
│  │                      FastAPI + Uvicorn                               │    │
│  │              Pydantic Validation · OpenAPI Docs                      │    │
│  └─────────────────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────────────────┘
                                      │
                                      ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                           AGENT ORCHESTRATION                                │
│  ┌─────────────────────────────────────────────────────────────────────┐    │
│  │                         LangGraph                                    │    │
│  │    Stateful Multi-Agent Workflows · Cycle Management                │    │
│  └─────────────────────────────────────────────────────────────────────┘    │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐     │
│  │    Intent    │  │ Managerial   │  │ Task Planner │  │   Action     │     │
│  │    Agent     │  │   Agent      │  │    Agent     │  │    Agent     │     │
│  └──────────────┘  └──────────────┘  └──────────────┘  └──────────────┘     │
└─────────────────────────────────────────────────────────────────────────────┘
                                      │
                                      ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                                AI & LLM                                      │
│  ┌─────────────────────────────────────────────────────────────────────┐    │
│  │                      OpenRouter Gateway                              │    │
│  │   Default: GPT-4o mini · Fallbacks: GPT-4o · Llama 3 70B · Claude · …   │    │
│  └─────────────────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────────────────┘
                                      │
                                      ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                            DATA & CACHE                                      │
│  ┌────────────────────────────┐  ┌────────────────────────────────────┐     │
│  │        PostgreSQL          │  │              Redis                 │     │
│  │    (Primary Database)      │  │    (Cache & State Management)      │     │
│  └────────────────────────────┘  └────────────────────────────────────┘     │
└─────────────────────────────────────────────────────────────────────────────┘
                                      │
                                      ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                           EXTERNAL SERVICES                                  │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐      │
│  │  GitHub  │  │  Notion  │  │ Google   │  │  Gmail   │  │ Sign-in  │      │
│  │   API    │  │   API    │  │Calendar  │  │   API    │  │  Google  │      │
│  └──────────┘  └──────────┘  └──────────┘  └──────────┘  └──────────┘      │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Backend Technologies

### 2.1 Core Framework

| Technology | Version | Purpose | Rationale |
|------------|---------|---------|-----------|
| **Python** | 3.11+ (`requires-python`); **3.12** in `Dockerfile` | Runtime | Async support, rich ecosystem, type hints |
| **FastAPI** | ≥0.115 (`pyproject.toml`) | Web Framework | Async native, automatic OpenAPI docs, Pydantic v2 |
| **Uvicorn** | ≥0.32 (`pyproject.toml`) | ASGI Server | High-performance, production-ready |

**Key Features Used:**
- Async/await for concurrent request handling
- Dependency injection for auth and DB sessions
- Lifespan context managers for startup/shutdown
- WebSocket support for real-time streaming

### 2.2 Agent Framework

| Technology | Version | Purpose | Rationale |
|------------|---------|---------|-----------|
| **LangGraph** | ≥0.2 (`pyproject.toml`) | Agent Orchestration | Stateful multi-agent workflows, cycle detection |
| **OpenAI Python SDK** | ≥1.0 | LLM client | Used with OpenRouter-compatible base URL where configured |

**Why LangGraph over other frameworks:**

| Feature | LangGraph | Custom Implementation |
|---------|-----------|----------------------|
| State management | Built-in | Manual |
| Cycle detection | Automatic | Complex |
| Conditional edges | Native | Custom logic |
| Checkpointing | Supported | Additional work |
| Streaming | First-class | Manual SSE |

### 2.3 Database & Cache

| Technology | Version | Purpose | Rationale |
|------------|---------|---------|-----------|
| **PostgreSQL** | 15+ | Primary Database | ACID compliance, JSON support, full-text search |
| **SQLAlchemy** | 2.0+ | ORM | Async support, migration compatibility |
| **asyncpg** | 0.29+ | PostgreSQL Driver | Fastest async driver for Python |
| **Alembic** | 1.12+ | Migrations | Version control for DB schema |
| **Redis** | 7+ | Cache & State | Sub-millisecond latency, data structures |

**PostgreSQL vs Alternatives:**

| Feature | PostgreSQL | SQLite | MySQL |
|---------|------------|--------|-------|
| Async support | ✅ (asyncpg) | ❌ | ✅ (aiomysql) |
| JSON operations | ✅ (excellent) | ✅ (limited) | ✅ (good) |
| Full-text search | ✅ (built-in) | ❌ | ✅ |
| Concurrency | ✅ | ❌ (write locks) | ✅ |
| Production ready | ✅ | ❌ | ✅ |

**Redis Data Structures Used:**
- `String`: Rate limiting counters, session tokens
- `Hash`: Session state, user context
- `List`: Task queues
- `Set`: Completed tasks tracking
- `Sorted Set`: Expiring cache entries

### 2.4 AI & LLM Integration

| Technology | Version | Purpose | Rationale |
|------------|---------|---------|-----------|
| **OpenRouter** | API v1 | LLM Gateway | Single API for multiple models, fallback support |
| **httpx** | 0.25+ | HTTP Client | Async, HTTP/2 support |

**Model defaults in this documentation (`project-docs` only):** **`openai/gpt-4o-mini`** is the **default** model. **`openai/gpt-4o`**, **`meta-llama/llama-3-70b-instruct`**, Claude-class routes, and other OpenRouter IDs are described as **fallbacks** when more capability or diversity is needed.

**Supported Models & Use Cases:**

| Model | Provider | Temperature | Use Case |
|-------|----------|-------------|-----------|
| `gpt-4o-mini` | OpenAI | 0.2-0.4 | **Default** (per docs): most agent/chat calls, cost-aware |
| `gpt-4o` | OpenAI | 0.3-0.5 | **Fallback**: heavier reasoning, summarization |
| `claude-3.5-sonnet` | Anthropic | 0.2-0.3 | **Fallback**: intent / decomposition style tasks (when selected) |
| `llama-3-70b` | Meta | 0.5-0.7 | **Fallback**: creative tasks, brainstorming |
| `gemini-pro` | Google | 0.3 | **Fallback**: backup, cost optimization |

**Why OpenRouter over direct API:**

| Feature | OpenRouter | Direct API |
|---------|------------|------------|
| Single API key | ✅ | ❌ (multiple keys) |
| Model fallback | ✅ | ❌ |
| Cost optimization | ✅ | ❌ (manual) |
| Unified response format | ✅ | ❌ (per provider) |
| Rate limiting | ✅ (per key) | ❌ (per model) |

### 2.5 Authentication & Security

| Technology | Version | Purpose | Rationale |
|------------|---------|---------|-----------|
| **Google Identity** | OAuth 2.0 / ID tokens | **End-user sign-in** | `@react-oauth/google` on the frontend; `POST /api/v1/auth/google` verifies the ID token and issues an app JWT ([`backend/app/api/routers/v1/auth.py`](../../backend/app/api/routers/v1/auth.py)) |
| **python-jose** / **PyJWT** | 3.3+ | App **JWT** signing | Session after Google login (`SECRET_KEY`, `ALGORITHM`) |
| **google-auth** | 2.x | Verify Google ID tokens | Used in `auth_google` |
| **cryptography** | 41+ | TLS / crypto helpers | MCP and HTTPS |

**Authentication flow (summary):**

1. User signs in with **Google** in the browser (`frontend/components/auth/SignIn.tsx`).
2. Frontend posts `{ id_token }` to **`POST /api/v1/auth/google`**.
3. Backend verifies the token, upserts `users` (by **`google_id`**, email, …), returns **`access_token`** and sets an **`httpOnly` cookie** (`set_access_cookies`).
4. `apiFetch` uses **`credentials: 'include'`** ([`frontend/lib/api/client.ts`](../../frontend/lib/api/client.ts)); WebSocket clients may read **`sessionStorage.access_token`** when a header/query JWT is required.

### 2.6 MCP (Model Context Protocol) Servers

| MCP Server | Library | Authentication | Rate Limits |
|------------|---------|----------------|-------------|
| **GitHub** | `httpx` | OAuth 2.0 / PAT | 5000 req/hour |
| **Notion** | `httpx` | Integration Token | 3 req/sec |
| **Google Calendar** | `google-api-python-client` | OAuth 2.0 | 10000 req/day |
| **Gmail** | `google-api-python-client` | OAuth 2.0 | 10000 req/day |

**MCP Server Interface:**

```python
# Base MCP Server abstract class
class BaseMCPServer(ABC):
    @abstractmethod
    async def list_tools(self) -> List[Tool]:
        pass
    
    @abstractmethod
    async def call_tool(self, name: str, arguments: dict) -> Any:
        pass
```

---

## 3. Frontend Technologies

### 3.1 Core Framework

| Technology | Version | Purpose | Rationale |
|------------|---------|---------|-----------|
| **Next.js** | 14.0+ | React Framework | App Router, SSR, API routes |
| **React** | 18.2+ | UI Library | Concurrent features, Server Components |
| **TypeScript** | 5.3+ | Language | Type safety, better DX |
| **Tailwind CSS** | 3.3+ | Styling | Utility-first, rapid development |

**Why Next.js App Router:**

| Feature | App Router | Pages Router |
|---------|------------|--------------|
| Server Components | ✅ | ❌ |
| Streaming | ✅ (built-in) | ❌ (manual) |
| Layout nesting | ✅ (easier) | ✅ (complex) |
| Loading UI | ✅ | ❌ |
| Error boundaries | ✅ | ❌ |

### 3.2 State Management

| Technology | Version | Purpose | Rationale |
|------------|---------|---------|-----------|
| **Zustand** | 4.4+ | Client State | Minimal boilerplate, TypeScript-first |
| **React Query** | 5.0+ | Server State | Caching, refetching, optimistic updates |
| **React Context** | Built-in | Global State | Theme, auth, notifications |

**State Management Strategy:**

```typescript
// Zustand store for chat state
interface ChatStore {
  messages: Message[];
  isStreaming: boolean;
  sessionId: string | null;
  addMessage: (message: Message) => void;
  setStreaming: (streaming: boolean) => void;
  clearMessages: () => void;
}

// React Query for API data
const { data: plans } = useQuery({
  queryKey: ['plans', userId],
  queryFn: () => fetchPlans(userId),
  staleTime: 30000, // 30 seconds
});
```

### 3.3 UI Components & Styling

| Technology | Version | Purpose | Rationale |
|------------|---------|---------|-----------|
| **Tailwind CSS** | 3.3+ | Styling | Utility-first, no CSS files |
| **Headless UI** | 1.7+ | Unstyled Components | Accessibility, keyboard navigation |
| **Heroicons** | 2.0+ | Icons | SVG icons, consistent design |
| **React Markdown** | 9.0+ | Markdown | AI responses formatting |
| **Syntax Highlighter** | 15.5+ | Code Blocks | PR diffs, code snippets |

**Design System:**

```css
/* tailwind.config.js */
module.exports = {
  theme: {
    extend: {
      colors: {
        primary: {
          50: '#eff6ff',
          500: '#3b82f6',
          700: '#1d4ed8',
        },
        secondary: {
          500: '#10b981',
        },
      },
      fontFamily: {
        sans: ['Inter', 'system-ui', 'sans-serif'],
        mono: ['JetBrains Mono', 'monospace'],
      },
      animation: {
        'pulse-slow': 'pulse 3s cubic-bezier(0.4, 0, 0.6, 1) infinite',
        'typing': 'typing 1s ease-in-out infinite',
      },
    },
  },
}
```

### 3.4 Real-time Communication

| Technology | Version | Purpose | Rationale |
|------------|---------|---------|-----------|
| **Server-Sent Events (SSE)** | HTML5 | Streaming Responses | One-way, automatic reconnection |
| **WebSocket** | RFC 6455 | Bidirectional | Future: collaborative features |

**SSE vs WebSocket:**

| Feature | SSE | WebSocket |
|---------|-----|-----------|
| Direction | Server → Client | Bidirectional |
| Reconnection | Automatic | Manual |
| HTTP/2 support | ✅ (multiplexing) | ✅ |
| Browser support | ✅ (all modern) | ✅ |
| Implementation | Simpler | Complex |
| Use case | AI streaming | Real-time collaboration |

---

## 4. Development Tools

### 4.1 Version Control & CI/CD

| Technology | Version | Purpose |
|------------|---------|---------|
| **Git** | 2.40+ | Version control |
| **GitHub Actions** | Latest | CI/CD pipeline |
| **pre-commit** | 3.5+ | Git hooks |
| **commitlint** | 18+ | Commit message validation |

**Git Hooks Configuration:**

```yaml
# .pre-commit-config.yaml
repos:
  - repo: https://github.com/astral-sh/ruff-pre-commit
    rev: v0.1.6
    hooks:
      - id: ruff
        args: [--fix]
      - id: ruff-format
  
  - repo: https://github.com/pre-commit/mirrors-mypy
    rev: v1.7.0
    hooks:
      - id: mypy
        args: [--ignore-missing-imports]
  
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v4.5.0
    hooks:
      - id: trailing-whitespace
      - id: end-of-file-fixer
      - id: check-yaml
      - id: check-json
```

### 4.2 Code Quality

| Technology | Version | Purpose |
|------------|---------|---------|
| **Ruff** | 0.1.6+ | Python linter & formatter (replaces flake8, black, isort) |
| **mypy** | 1.7+ | Static type checking |
| **ESLint** | 8.56+ | TypeScript linting |
| **Prettier** | 3.1+ | Code formatting |
| **pytest** | 7.4+ | Testing framework |

**VS Code Extensions (Recommended):**
- Python (`ms-python.python`)
- Ruff (`charliermarsh.ruff`)
- Tailwind CSS (`bradlc.vscode-tailwindcss`)
- Prettier (`esbenp.prettier-vscode`)

### 4.3 API Development

| Technology | Version | Purpose |
|------------|---------|---------|
| **Postman** | Latest | API testing |
| **OpenAPI/Swagger** | 3.0 | API documentation |
| **HTTPie** | 3.2+ | CLI HTTP client |

**FastAPI Automatic Documentation:**
- Swagger UI: `http://localhost:8000/docs`
- ReDoc: `http://localhost:8000/redoc`

---

## 5. Infrastructure & Deployment

### 5.1 Deployment Options

| Option | Backend | Frontend | Database | Cache |
|--------|---------|----------|----------|-------|
| **Local dev** | `uv run uvicorn` (FastAPI) | `next dev` / `yarn dev` | PostgreSQL (local or remote) | Redis (local or remote) |
| **Production (GCP — implemented)** | **Cloud Run** (single container) | **Static Next.js** baked into same image (`frontend/out` → FastAPI `static/`) | **Cloud SQL for PostgreSQL** (private IP) | **Memorystore (Redis)** |
| **IaC** | [terraform/gcp](../../terraform/gcp) provisions VPC, VPC connector, Artifact Registry, Docker build+push, Secret Manager IAM, Cloud Run env | | | |

The root [Dockerfile](../../Dockerfile) builds the production image: Node 20 builds the frontend; Python 3.12 + `uv sync` runs the API. Terraform’s `docker_image` resource uses repo root as build context ([terraform/gcp/main.tf](../../terraform/gcp/main.tf)).

### 5.2 Environment Variables

**Local (`backend/.env`):** the app reads discrete **`POSTGRES_*`** and **`REDIS_*`** keys; [`DATABASE_URL`](../../backend/app/config.py) is derived in code (`Settings.DATABASE_URL`), not required as a single env var.

```bash
# Backend (.env) — illustrative
POSTGRES_HOST=localhost
POSTGRES_PORT=5432
POSTGRES_USER=postgres
POSTGRES_PASSWORD=postgres
POSTGRES_DB=personal_ai_agent
REDIS_HOST=localhost
REDIS_PORT=6379
REDIS_DB=0
OPENROUTER_API_KEY=sk-or-v1-xxx
# Docs: default gpt-4o-mini; fallbacks in OPENROUTER_FALLBACK_MODELS (runtime may differ)
OPENROUTER_DEFAULT_MODEL=openai/gpt-4o-mini
OPENROUTER_FALLBACK_MODELS=openai/gpt-4o,meta-llama/llama-3-70b-instruct
# Plus GOOGLE_CLIENT_ID / GOOGLE_CLIENT_SECRET (sign-in), SECRET_KEY (JWT), MCP OAuth secrets as used in your deployment
```

**GCP (Cloud Run):** Terraform sets the same variable names as in [`terraform/gcp/main.tf`](../../terraform/gcp/main.tf) — including `POSTGRES_HOST` = Cloud SQL private IP, `REDIS_HOST` = Memorystore host, `OPENROUTER_DEFAULT_MODEL` from `openrouter_default_model`, and Secret Manager refs for `SECRET_KEY`, `POSTGRES_PASSWORD`, optional `OPENROUTER_API_KEY`, OAuth secrets, etc. See [project-docs/deployment/gcp-cloud-run.md](../deployment/gcp-cloud-run.md).

### 5.3 Resource Requirements

| Component | CPU | Memory | Storage |
|-----------|-----|--------|---------|
| Backend API | 2 cores | 2 GB | 10 GB |
| PostgreSQL | 2 cores | 4 GB | 50 GB+ |
| Redis | 1 core | 1 GB | 10 GB |
| Frontend | 1 core | 512 MB | 5 GB |

---

## 6. Monitoring & Observability

### 6.1 Logging & Metrics

| Technology | Purpose | Use Case |
|------------|---------|----------|
| **Python logging** | Application logs | Structured JSON logs |
| **OpenTelemetry** | Distributed tracing | LangGraph workflow tracing |
| **Prometheus** (optional) | Metrics collection | Request rates, latency |
| **Grafana** (optional) | Visualization | Dashboards |

**Structured Logging Format:**

```json
{
  "timestamp": "2026-04-21T10:00:00Z",
  "level": "INFO",
  "agent": "managerial_agent",
  "request_id": "req_abc123",
  "user_id": "user_456",
  "message": "Processing request",
  "duration_ms": 2450,
  "intent_type": "agenda_preparation"
}
```

### 6.2 Error Tracking

| Technology | Purpose |
|------------|---------|
| **Sentry** (optional) | Error tracking, performance monitoring |
| **Rollbar** (optional) | Real-time error alerts |

---

## 7. Dependencies Summary

### 7.1 Backend Dependencies

Pinned in **`backend/pyproject.toml`** and **`backend/uv.lock`** (install with **`uv sync`**). Representative direct dependencies:

```toml
# Excerpt — see backend/pyproject.toml for the full list
dependencies = [
    "mcp[cli]",
    "fastapi>=0.115",
    "uvicorn[standard]>=0.32",
    "pydantic-settings>=2.6",
    "sqlalchemy[asyncio]>=2.0",
    "asyncpg>=0.30",
    "alembic>=1.14",
    "redis>=5.2",
    "httpx>=0.28",
    "PyJWT[crypto]>=2.9",
    "langgraph>=0.2",
    "google-auth>=2.30",
    "openai>=1.0",
    "notion-client>=2.2.1",
    "google-api-python-client>=2.128.0",
    # …
]
```

### 7.2 Frontend Dependencies

From **`frontend/package.json`** (as committed):

```json
{
  "name": "frontend",
  "version": "0.1.0",
  "private": true,
  "scripts": {
    "dev": "next dev",
    "build": "STATIC_EXPORT=1 next build",
    "start": "next start",
    "lint": "next lint"
  },
  "dependencies": {
    "@react-oauth/google": "^0.13.5",
    "date-fns": "^4.1.0",
    "lucide-react": "^1.9.0",
    "next": "14.2.18",
    "react": "^18",
    "react-dom": "^18",
    "sonner": "^2.0.7",
    "zustand": "^5.0.12"
  },
  "devDependencies": {
    "@types/node": "^20",
    "@types/react": "^18",
    "@types/react-dom": "^18",
    "eslint": "^8",
    "eslint-config-next": "14.2.18",
    "postcss": "^8",
    "tailwindcss": "^3.4.1",
    "typescript": "^5"
  }
}
```

---

## 8. Decision Matrix & Rationale

### 8.1 Framework Decisions

| Decision | Options | Selected | Rationale |
|----------|---------|----------|-----------|
| Backend Framework | FastAPI, Django, Flask | **FastAPI** | Async native, OpenAPI, performance |
| Agent Framework | LangGraph, AutoGen, Custom | **LangGraph** | State management, cycle handling |
| Frontend | Next.js, Vite, CRA | **Next.js** | SSR, API routes, streaming |
| Database | PostgreSQL, MongoDB, SQLite | **PostgreSQL** | ACID, JSON support, reliability |
| Cache | Redis, Memcached, In-memory | **Redis** | Data structures, persistence |
| LLM Gateway | OpenRouter, Direct, LiteLLM | **OpenRouter** | Multi-model, fallback, cost control |
| Auth | Clerk, Auth0, Google-only | **Google Sign-In + app JWT** | Matches current frontend/backend; no Clerk in `frontend/package.json` |

### 8.2 Trade-offs Analyzed

| Area | Trade-off | Decision |
|------|-----------|----------|
| **Performance vs Complexity** | Redis adds complexity but improves performance | Accept Redis for state management |
| **Flexibility vs Standardization** | Multiple LLM models increase complexity | Use OpenRouter for unified interface |
| **Real-time vs Simplicity** | Streaming responses complex to implement | Implement SSE for AI responses |
| **Type Safety vs Speed** | TypeScript/Pydantic adds dev time but prevents bugs | Prioritize type safety |

---

## 9. Version Strategy

### 9.1 Versioning Scheme

```
MAJOR.MINOR.PATCH
- MAJOR: Incompatible API changes
- MINOR: New features (backwards compatible)
- PATCH: Bug fixes
```

### 9.2 Current Versions

| Component | Current (repo) | Notes |
|-----------|----------------|-------|
| Python | 3.11+ required; **3.12** in `Dockerfile` | Local dev often 3.11; lock file pins resolved versions |
| FastAPI / Uvicorn | Lower bounds in `pyproject.toml` | Exact builds in `uv.lock` |
| Next.js | **14.2.18** | See `frontend/package.json` |
| LangGraph | **≥0.2** | See `backend/pyproject.toml` |
| PostgreSQL | 15+ typical locally | Cloud SQL version set in Terraform |
| Redis | 7.x typical | Used for cache / rate limiting where enabled |

### 9.3 Upgrade Policy
- Security patches: Within 48 hours
- Minor version updates: Monthly review
- Major version updates: Quarterly with testing

---

## 10. Security Considerations

### 10.1 Data Encryption

| Data Type | At Rest | In Transit | Method |
|-----------|---------|------------|--------|
| User credentials | ✅ | ✅ | bcrypt + TLS |
| MCP tokens | ✅ | ✅ | AES-256 + TLS |
| Chat history | ✅ | ✅ | TLS |
| Audit logs | ✅ | ✅ | TLS |

### 10.2 API Security

| Layer | Protection | Implementation |
|-------|-----------|----------------|
| Authentication | JWT | Issued by FastAPI after Google ID token verification |
| Rate Limiting | Redis | 100 req/min per user |
| Input Validation | Pydantic | Schema validation |
| CORS | Origin checking | Configurable whitelist |
| SQL Injection | ORM | SQLAlchemy parameters |

---

## 11. Development Environment Setup

### 11.1 Quick Start

```bash
# Clone repository
git clone https://github.com/your-org/personal-ai-agent.git
cd personal-ai-agent

# Backend setup (uv — see backend/pyproject.toml + uv.lock)
cd backend
cp .env.example .env
# Edit .env with your credentials
uv sync

# Frontend setup (package manager: npm or yarn — repo uses a lockfile if present)
cd ../frontend
cp .env.example .env.local
# Edit .env.local with your credentials
# Pick one package manager (both yarn.lock and package-lock.json may be present)
yarn install   # or: npm install

# Start services
# Terminal 1: PostgreSQL & Redis (or Docker equivalents)
brew services start postgresql
brew services start redis

# Terminal 2: Backend
cd backend
uv run alembic upgrade head
uv run uvicorn app.main:app --reload --host 0.0.0.0 --port 8000

# Terminal 3: Frontend
cd ../frontend
yarn dev       # or: npm run dev

# Open browser — frontend http://localhost:3000, API docs http://localhost:8000/docs
```

### 11.2 Required System Tools

```bash
# macOS (examples)
brew install uv python@3.11 postgresql@15 redis node@20

# Ubuntu/Debian (examples)
sudo apt update
sudo apt install python3.11 postgresql-15 redis-server
# Install Node 20+ from NodeSource or nvm; install uv from https://docs.astral.sh/uv/

# Windows (using Chocolatey) — examples
choco install python postgresql redis nodejs
# Install uv: https://docs.astral.sh/uv/
```

---

## 12. Glossary

| Term | Definition |
|------|------------|
| **MCP Server** | Model Context Protocol server - provides tools for external services |
| **LangGraph** | Framework for building stateful multi-agent applications |
| **OpenRouter** | Unified API gateway for multiple LLM providers |
| **SSE** | Server-Sent Events - streaming protocol for one-way communication |
| **Google OAuth** | End-user sign-in; separate OAuth flows for Calendar/Gmail MCP |
| **Pydantic** | Data validation library for Python |
| **SQLAlchemy** | SQL toolkit and ORM for Python |
| **Zustand** | Small, fast state management for React |

---

This technology stack document serves as the single source of truth for all technical decisions in the Personal AI Agent project. All team members should refer to this document when making technology-related decisions or when onboarding new developers.