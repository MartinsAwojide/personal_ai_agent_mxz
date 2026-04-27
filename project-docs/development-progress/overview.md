# Personal AI Agent - Project Overview Document

---

## Document Control

| Version | Date | Author | Status |
|---------|------|--------|--------|
| 1.0 | 2026-04-21 | Project Lead | Final |

---

## 1. Executive Summary

### 1.1 What is Personal AI Agent?

**Personal AI Agent** is a multi-agent AI system that understands natural language commands and automatically executes complex workflows across your productivity tools. Instead of manually switching between GitHub, Notion, Calendar, and Gmail, you simply type what you want, and the AI agent orchestrates everything.

### 1.2 The Problem We Solve

**The Current Reality:**
- You spend 30-60 minutes daily switching between tools
- Context is scattered across GitHub (code), Notion (docs), Calendar (meetings), and Gmail (communication)
- Manual workflows are repetitive and error-prone
- Existing AI tools are chatbots that can't actually DO anything

**Our Solution:**
- One natural language interface for all your tools
- AI agents that actually execute tasks, not just chat
- Automatic context gathering and summarization
- Structured outputs ready for action

### 1.3 Key Capabilities

| Command | What It Does |
|---------|---------------|
| "Prepare for tomorrow's standup" | Fetches calendar events, summarizes PRs, creates agenda in Notion |
| "What PRs need my review?" | Lists open PRs with summaries and review status |
| "Summarize my week" | Aggregates commits, PRs, meetings, and emails |
| "Create a meeting note for the sprint planning" | Creates Notion page with calendar event details |

---

## 2. How It Works

### 2.1 Agent architecture (LangGraph)

The system uses four specialized nodes in a **LangGraph** workflow (see [final-implementation/agent-graph-flow.md](../final-implementation/agent-graph-flow.md) for routing). Roles **as implemented in code**:

```
                    ┌─────────────────┐
                    │     USER        │
                    │  "Prepare for   │
                    │  standup"       │
                    └────────┬────────┘
                             │
                             ▼
┌────────────────────────────────────────────────────────────────────┐
│                    1. INTENT AGENT                                 │
│                    Classifies request → structured intent          │
│                    (e.g. agenda_preparation, confidence: 0.95)     │
└────────────────────────────────────────────────────────────────────┘
                             │
                             ▼
┌────────────────────────────────────────────────────────────────────┐
│                    2. MANAGERIAL AGENT                             │
│                    Orchestrates LangGraph: routes intent →        │
│                    planner / action / response                     │
└────────────────────────────────────────────────────────────────────┘
                             │
                             ▼
┌────────────────────────────────────────────────────────────────────┐
│                    3. TASK PLANNER AGENT                           │
│                    LLM decomposer: intent → JSON task list         │
│                    (tools, parameters, execution_order)             │
└────────────────────────────────────────────────────────────────────┘
                             │
                             ▼
┌────────────────────────────────────────────────────────────────────┐
│                    4. ACTION AGENT                                 │
│                    Runs MCP tools (GitHub, Notion, Calendar, Gmail) │
│                    Loops with planner until tasks complete or error  │
└────────────────────────────────────────────────────────────────────┘
                             │
                             ▼
┌────────────────────────────────────────────────────────────────────┐
│                    5. RESPONSE AGENT (final node)                  │
│                    Natural-language answer back to the user        │
└────────────────────────────────────────────────────────────────────┘
                             │
                             ▼
                    ┌─────────────────┐
                    │     USER        │
                    │  "Here's your   │
                    │  standup prep"  │
                    └─────────────────┘
```

**Production (GCP):** the same graph runs inside **Cloud Run** (single container: FastAPI + static Next.js). See [deployment/gcp-cloud-run.md](../deployment/gcp-cloud-run.md) and [terraform/gcp/README.md](../../terraform/gcp/README.md). The live **HTTPS origin** is `terraform output -raw cloud_run_url` from `terraform/gcp` (no separate marketing URL is assumed in this doc).

### 2.2 Simple Example Flow

**You type:** "Prepare for tomorrow's standup"

**What happens behind the scenes:**

1. **Intent Agent** recognizes this as an "agenda preparation" request with high confidence and extracts entities.

2. **Managerial Agent** (LangGraph) routes to the **Task Planner**, which calls the LLM with the MCP tool catalog and produces a **structured JSON plan** (e.g. list calendar → list PRs → create Notion page).

3. **Action Agent** runs each task via **MCP** (Google Calendar, GitHub, Notion APIs).

4. **Response Agent** turns tool outputs into the final natural-language answer.

5. **You receive:** A formatted response with calendar events, PR summaries, and a link to your Notion agenda (when integrations are connected).

### 2.3 Supported Integrations

| Integration | What We Can Do |
|-------------|----------------|
| **GitHub** | List PRs, summarize commits, create issues, get review status |
| **Notion** | Create pages, update documents, extract agenda items, search databases |
| **Google Calendar** | Fetch events, find free time, create meetings, get daily agenda |
| **Gmail** | Summarize threads, search emails, extract action items |

---

## 3. Technology Stack

### 3.1 At a Glance

| Layer | Technology | Why |
|-------|------------|-----|
| **Frontend** | Next.js 14 + React | Fast, modern UI with real-time streaming |
| **Backend** | FastAPI (Python) | High-performance async API |
| **AI Orchestration** | LangGraph | Stateful multi-agent workflows |
| **LLM Gateway** | OpenRouter | Docs: **`openai/gpt-4o-mini`** as default; **`openai/gpt-4o`**, Llama-class models, etc. as **fallbacks** via one API |
| **Database** | PostgreSQL | Reliable, ACID-compliant storage |
| **Cache** | Redis | Lightning-fast state management |
| **Auth** | **Google Sign-In** + app **JWT** (cookie + optional `sessionStorage` for WebSocket) | `POST /api/v1/auth/google`; `SECRET_KEY` signs tokens ([`backend/app/api/routers/v1/auth.py`](../../backend/app/api/routers/v1/auth.py)) |

### 3.2 Why These Choices?

| Decision | Alternatives | Why We Chose This |
|----------|--------------|-------------------|
| **FastAPI over Django** | Django, Flask | Async native, automatic API docs, better performance |
| **LangGraph over custom** | Custom orchestration | Built-in state management, cycle detection, streaming |
| **OpenRouter over direct** | Direct API calls | One key for all models, automatic fallback, cost optimization |
| **PostgreSQL over MongoDB** | MongoDB, SQLite | ACID compliance, JSON support, reliability |
| **Next.js over Vite** | Vite, CRA | Server components, API routes, built-in streaming |

---

## 4. Key Features

### 4.1 Natural Language Interface

Simply type what you want in plain English:

```
✓ "What's on my calendar today?"
✓ "Show me PRs that need review"
✓ "Summarize emails from yesterday"
✓ "Create a project update for the team"
✓ "What did I work on last week?"
```

### 4.2 Smart Task Decomposition

The system automatically breaks complex requests into steps:

**Request:** "Prepare for tomorrow's standup"

**Decomposed into:**
1. Fetch calendar events (runs immediately)
2. List open PRs (runs immediately)
3. Create Notion agenda (waits for 1 & 2)

### 4.3 Real-Time Streaming

Watch the AI work in real-time:

```
→ Understanding your request...
→ Fetching calendar events... (2 events found)
→ Checking GitHub PRs... (3 PRs need review)
→ Creating Notion agenda... (done)
→ Finalizing response...
```

### 4.4 Structured Output

Responses are formatted for action:

```markdown
## 📅 Tomorrow's Calendar (April 22, 2026)

- **10:00 AM** - Sprint Planning (1 hour)
- **2:00 PM** - Code Review (30 min)

## 🔀 Pull Requests Needing Review

- **#245**: Auth middleware (by @alice) - Ready for review
- **#247**: Fix timeout bug (by @bob) - Changes requested

## 📝 Agenda Created in Notion

[ ] Review PR #245
[ ] Discuss sprint outcomes
[ ] Update team on blockers

[View Agenda →](https://notion.so/...)
```

### 4.5 MCP Server Connections

Connect your tools with one click OAuth:

```
┌────────────────────────────────────────────┐
│         Connected Services                 │
├────────────────────────────────────────────┤
│ ✓ GitHub     • Connected as @username     │
│ ✓ Notion     • Connected to Workspace     │
│ ✓ Calendar   • Connected (Gmail account)  │
│ ○ Gmail      • Connect to enable emails   │
└────────────────────────────────────────────┘
```

---

## 5. User Journey

### 5.1 First-Time User

1. **Sign in** with **Google** (OAuth ID token to the API; app-issued JWT session)
2. **Connect your tools** with one-click OAuth
3. **Type your first command** - "Prepare for tomorrow's standup"
4. **Watch the magic happen** - See real-time progress
5. **Get results** - Formatted response with action items

### 5.2 Daily Usage

**Morning (5 minutes):**
```
"Prepare for standup" → Get agenda, PRs, calendar
```

**During work (as needed):**
```
"What PRs are blocking me?" → List of PRs needing attention
"Summarize my afternoon" → Calendar + action items
```

**End of day (2 minutes):**
```
"What did I accomplish today?" → Summary of commits, PRs, meetings
```

---

## 6. Success Metrics

### 6.1 Target KPIs

| Metric | Target | Measurement |
|--------|--------|-------------|
| Time saved per day | 30-45 minutes | User surveys |
| Intent classification accuracy | >90% | Manual review |
| Task completion rate | >95% | System logs |
| User retention (weekly) | >80% | Analytics |
| Average response time | <3 seconds | System metrics |

### 6.2 Success Stories (Expected)

**Software Engineer:**
> "I save 45 minutes every morning. Instead of checking 4 different tools, I just ask the AI to prepare my standup."

**Team Lead:**
> "I can quickly see what my team accomplished without digging through GitHub and Notion separately."

**Remote Worker:**
> "Starting my day with a single prompt gives me everything I need - calendar, pending reviews, and action items."

---

## 7. Roadmap

### Phase 1: Foundation (Weeks 1-2) ✅
- [ ] Project setup and architecture
- [ ] Basic FastAPI backend
- [ ] Next.js frontend skeleton
- [ ] PostgreSQL + Redis setup

### Phase 2: Core Agents (Weeks 3-5)
- [x] Intent Agent with LLM classification
- [x] Task Planner Agent with dependency tracking and JSON plans
- [x] Action Agent with MCP execution
- [x] Managerial Agent (LangGraph orchestration)

### Phase 3: Integrations (Weeks 6-7)
- [x] GitHub MCP (PRs, commits, issues, repo metadata)
- [x] Notion MCP (pages, databases)
- [x] Calendar MCP (events, scheduling)
- [x] Gmail MCP (emails, threads)

### Phase 4: Production (Week 8)
- [x] OAuth-related configuration for Google / GitHub / Notion (per integration)
- [ ] Rate limiting and error handling (ongoing hardening)
- [ ] Monitoring and logging (beyond application logs)
- [x] **GCP deployment:** Terraform module (`terraform/gcp`) — Cloud Run, Cloud SQL (private), Memorystore Redis, Secret Manager, VPC connector (see [deployment/gcp-cloud-run.md](../deployment/gcp-cloud-run.md))

### Future Enhancements

| Feature | Timeline | Description |
|---------|----------|-------------|
| Slack integration | Q2 2026 | Run commands from Slack |
| Custom workflows | Q3 2026 | Save and reuse command sequences |
| Mobile app | Q4 2026 | iOS/Android native apps |
| Team collaboration | Q1 2027 | Shared workflows and reporting |

---

## 8. Getting Started

### 8.1 For End Users

1. **Open** the app at your deployment URL — for GCP, run `terraform output -raw cloud_run_url` in `terraform/gcp` after apply (same origin serves UI + API).
2. **Sign in** with **Google** (`GOOGLE_CLIENT_ID` / `GOOGLE_CLIENT_SECRET` in `backend/.env` or Cloud Run env from Terraform).
3. **Connect** integrations (GitHub, Notion, Google) where the product exposes OAuth or tokens.
4. **Start typing** commands in the chat UI.

### 8.2 For Developers (local)

```bash
# Clone the repository (use your org’s URL)
git clone <your-repo-url>
cd personal-ai-agent

# Backend: prefer uv (see backend/README.md)
cd backend
cp .env.example .env
# Edit .env: POSTGRES_*, REDIS_*, OPENROUTER_*, auth keys, etc.

uv sync
uv run uvicorn app.main:app --reload --host 0.0.0.0 --port 8000

# Frontend (separate terminal during dev)
cd ../frontend
yarn install   # or npm install
cp .env.example .env.local
# Set NEXT_PUBLIC_API_URL=http://localhost:8000 (or your backend URL)

yarn dev       # or npm run dev

# Open http://localhost:3000
```

PostgreSQL and Redis can run locally (Homebrew, Docker, or a shared dev instance) — match `POSTGRES_*` and `REDIS_*` in `backend/.env`. Alternatively use `./start_project.sh` if your team maintains it.

### 8.3 For operators (GCP)

See **[deployment/gcp-cloud-run.md](../deployment/gcp-cloud-run.md)** and **[terraform/gcp/README.md](../../terraform/gcp/README.md)** — `terraform apply`, migrations against Cloud SQL private IP, then align `HOST` / `CORS_ORIGINS` with `cloud_run_url`.

### 8.4 Requirements

| For Users | For Developers |
|-----------|----------------|
| Modern web browser | Python 3.12+ (repo), `uv` recommended |
| GitHub account (for GitHub features) | Node.js 20+ (frontend Dockerfile uses 20) |
| Notion account (for Notion features) | PostgreSQL 15+ |
| Google account (Calendar/Gmail) | Redis 7+ |
| (Optional) Gmail access | API keys (OpenRouter); Google user sign-in + MCP OAuth for tools |

---

## 9. Cost Structure

### 9.1 For End Users (Estimated)

| Plan | Price | Features |
|------|-------|----------|
| **Free** | $0 | 50 requests/month, basic integrations |
| **Pro** | $15/month | Unlimited requests, all integrations, priority support |
| **Team** | $50/month | 5 users, shared workflows, admin controls |

### 9.2 Operational Costs (Monthly)

Rough **planning** numbers — validate in **GCP Billing** and OpenRouter usage for your project.

| Service | Development (typical) | Production-style (GCP + usage) |
|---------|------------------------|---------------------------------|
| OpenRouter (LLM) | Low / pay-as-you-go | Scales with tokens and model choice |
| PostgreSQL | $0 (local) | **Cloud SQL** — tier from `cloud_sql_tier` (e.g. `db-f1-micro` for small envs) |
| Redis | $0 (local) | **Memorystore** — `redis_memory_size_gb` |
| App compute | $0 (local) | **Cloud Run** — CPU, memory, `min_instances`, requests |
| Frontend hosting | $0 (local `next dev`) | **Included** in same Cloud Run container (static export + FastAPI) |
| Auth (Google OAuth clients, if billed) | Often $0 at moderate scale | Per Google Cloud / product billing |
| **Notes** | | No AWS RDS/ElastiCache in this repo’s Terraform; see [gcp-cloud-run.md](../deployment/gcp-cloud-run.md) |

---

## 10. Comparison with Alternatives

| Feature | Personal AI Agent | ChatGPT | Custom Scripts | Manual Work |
|---------|-------------------|---------|----------------|-------------|
| **Executes actions** | ✅ | ❌ (read-only) | ✅ | ❌ |
| **Multi-tool workflows** | ✅ | ❌ | ✅ (complex) | ❌ |
| **Natural language** | ✅ | ✅ | ❌ | ❌ |
| **Real-time status** | ✅ | ❌ | ❌ | N/A |
| **No coding required** | ✅ | ✅ | ❌ | N/A |
| **Structured output** | ✅ | ❌ | ✅ | ❌ |
| **Learning curve** | Low | Low | High | None |

**Why Personal AI Agent is better:**
- ChatGPT can't actually DO things (can't create Notion pages or review PRs)
- Custom scripts require programming knowledge
- Manual work is slow and error-prone

---

## 11. Risks & Mitigations

| Risk | Impact | Mitigation |
|------|--------|------------|
| **API rate limits** | Medium | Implement caching, queuing, and user notifications |
| **LLM hallucinations** | High | Validation layer, confidence scoring, clarification prompts |
| **OAuth token expiry** | Medium | Automatic refresh, clear user prompts |
| **Complex dependency cycles** | Low | Task Planner validates before execution |
| **Cost overruns** | Medium | Rate limiting, cost alerts, user quotas |

---

## 12. Support & Resources

### 12.1 Documentation

| Resource | Location |
|----------|----------|
| GCP / Cloud Run (slides + runbook) | [project-docs/deployment/gcp-cloud-run.md](../deployment/gcp-cloud-run.md) |
| Terraform GCP module | [terraform/gcp/README.md](../../terraform/gcp/README.md) |
| API Reference (local) | `http://localhost:8000/docs` |
| API Reference (deployed) | `https://<your-cloud-run-host>/docs` |
| Repository root | `README.md` |

### 12.2 Contact

Use your organization’s **GitHub Issues / team channel** for bugs, features, and security reports (no generic support addresses are maintained in this document).

---

## 13. Glossary

| Term | Definition |
|------|------------|
| **Agent** | An AI component with a specific role (Intent, Managerial, etc.) |
| **MCP** | Model Context Protocol - standard for tool-calling AI |
| **MCP Server** | A service that provides tools for a specific platform (GitHub, Notion) |
| **LangGraph** | Framework for building stateful multi-agent applications |
| **OpenRouter** | Unified API for multiple LLM providers; in **`project-docs`**, **gpt-4o-mini** is the documented default and larger models are **fallbacks** |
| **Task Decomposition** | Breaking a complex request into smaller steps |
| **Dependency Graph** | Map of which tasks depend on others |
| **Streaming** | Real-time response delivery as the AI thinks |

---

## 14. Conclusion

**Personal AI Agent** transforms how you work with your tools. Instead of context switching between 4+ applications, you get a single natural language interface that understands intent, plans execution, tracks progress, and delivers structured results.

**Key Takeaways:**
- ✅ **Save 30-45 minutes daily** on repetitive tasks
- ✅ **One interface** for GitHub, Notion, Calendar, Gmail
- ✅ **No coding required** - just type what you want
- ✅ **Real-time feedback** as tasks execute
- ✅ **Structured outputs** ready for action

**Ready to get started?**
- **Users:** Open your deployed URL (e.g. `terraform output -raw cloud_run_url` on GCP).
- **Developers:** Clone the repository, configure `backend/.env`, and follow §8.2 above.
- **Operators:** Follow [gcp-cloud-run.md](../deployment/gcp-cloud-run.md) for Terraform and post-deploy steps.

---

*This overview document is living documentation. For the latest information, please refer to the project repository or contact the project team.*