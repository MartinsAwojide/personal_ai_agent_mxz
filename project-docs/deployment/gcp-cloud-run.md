# GCP production deployment (Cloud Run + Terraform)

Slide-friendly reference aligned with [terraform/gcp](../../terraform/gcp), the root [Dockerfile](../../Dockerfile), and [backend/app/config.py](../../backend/app/config.py). For day-to-day commands, see [terraform/gcp/README.md](../../terraform/gcp/README.md).

**Model wording in `project-docs` only:** **`openai/gpt-4o-mini`** is documented here as the **default** OpenRouter model for agents and chat. **Fallback** models include **`openai/gpt-4o`**, **`meta-llama/llama-3-70b-instruct`**, and other OpenRouter IDs used when a heavier or alternate model is needed. (Runtime values still come from `OPENROUTER_DEFAULT_MODEL` / `OPENROUTER_FALLBACK_MODELS` in env and Terraform.)

---

## Slide 1 — One-line story

One **HTTPS URL** serves the whole product: **Next.js static export** (UI) and **FastAPI** (API + WebSocket) in a single **Cloud Run** revision. Database and cache live on **private IPs** in GCP; secrets live in **Secret Manager**.

Get the URL after deploy:

```bash
cd terraform/gcp && terraform output -raw cloud_run_url
```

Use that value for **`HOST`**, **`CORS_ORIGINS`**, and Google OAuth **Authorized JavaScript origins** (see runbook below).

---

## Slide 2 — Architecture (Mermaid)

```mermaid
flowchart LR
  subgraph clients [Clients]
    Browser[Browser]
  end

  subgraph gcp [GCP project]
    CR[CloudRun_gen2]
    AR[ArtifactRegistry]
    SM[SecretManager]
    VPC[VPC_network]
    CONN[VPC_access_connector]
    SQL[CloudSQL_Postgres_private]
    REDIS[Memorystore_Redis]
  end

  subgraph external [External APIs]
    OR[OpenRouter]
    GH[GitHub_API]
    NT[Notion_API]
    GG[Google_OAuth_and_APIs]
  end

  Browser -->|HTTPS| CR
  CR -->|image_pull| AR
  CR -->|secret_accessor| SM
  CR -->|private_ranges| CONN
  CONN --> SQL
  CONN --> REDIS
  CR -->|HTTPS_egress| OR
  CR -->|HTTPS_egress| GH
  CR -->|HTTPS_egress| NT
  CR -->|HTTPS_egress| GG
  VPC --- CONN
```

**Terraform mapping**

| Diagram block | Resource / file |
|---------------|------------------|
| Cloud Run | `google_cloud_run_v2_service.app` in [main.tf](../../terraform/gcp/main.tf) |
| VPC + connector | [network.tf](../../terraform/gcp/network.tf) — `google_compute_network`, `google_vpc_access_connector` |
| Cloud SQL | [cloudsql.tf](../../terraform/gcp/cloudsql.tf) — private IP, no public IPv4 |
| Memorystore | [redis.tf](../../terraform/gcp/redis.tf) |
| Secrets | [secrets.tf](../../terraform/gcp/secrets.tf) + IAM in [main.tf](../../terraform/gcp/main.tf) |
| Container image | Root [Dockerfile](../../Dockerfile): Node builds `frontend/out` → copied to `./static`; `uv run uvicorn` on `${PORT:-8000}`; Terraform `docker_image` / `docker_registry_image` in [main.tf](../../terraform/gcp/main.tf) |

**Egress note:** Cloud Run template sets `vpc_access { egress = "PRIVATE_RANGES_ONLY" }` so traffic to **RFC1918/private** destinations (Cloud SQL private IP, Redis private host) uses the **VPC connector**. Traffic to public HTTPS endpoints (OpenRouter, GitHub, Google) uses Cloud Run’s default internet path (not drawn as a separate edge in Terraform).

---

## Slide 3 — Local development vs GCP production

| Topic | Local | GCP (Terraform) |
|-------|--------|-----------------|
| **App process** | `uvicorn` + `next dev` (or combined scripts) | Single container: uvicorn + static UI from [Dockerfile](../../Dockerfile) |
| **Postgres** | Your machine / Docker / cloud dev instance | **Cloud SQL for PostgreSQL 15**, private IP only ([cloudsql.tf](../../terraform/gcp/cloudsql.tf)) |
| **Redis** | Local `redis-server` | **Memorystore (Redis)** ([redis.tf](../../terraform/gcp/redis.tf)) |
| **Config** | `backend/.env` | Cloud Run **env** + **Secret Manager** refs ([main.tf](../../terraform/gcp/main.tf)) |
| **JWT / cookies** | `SECRET_KEY` in `.env`, `SECURE_COOKIES` often false | `secret_key` → Secret Manager; `secure_cookies` true; **`HOST`** must match service URL |
| **LLM model (docs)** | Default **`openai/gpt-4o-mini`**; fallbacks e.g. **`openai/gpt-4o`**, **`meta-llama/llama-3-70b-instruct`** | Same env keys: `OPENROUTER_DEFAULT_MODEL` / `OPENROUTER_FALLBACK_MODELS`; Terraform sets `OPENROUTER_DEFAULT_MODEL` from `openrouter_default_model` ([variables.tf](../../terraform/gcp/variables.tf)) |
| **CORS** | localhost origins | `cors_origins` must list real **`https://…run.app`** (or custom domain) |

Backend builds `DATABASE_URL` from discrete **`POSTGRES_*`** variables in code ([config.py](../../backend/app/config.py)); Terraform sets those on Cloud Run rather than a single `DATABASE_URL` string.

---

## Slide 4 — Operational runbook (condensed)

1. **Prerequisites:** GCP project + billing; Terraform ≥ 1.5; Docker; `gcloud` CLI.
2. **Auth:** `gcloud auth login`, `gcloud auth application-default login`, `gcloud config set project <id>`.
3. **Variables:** `cp terraform/gcp/terraform.tfvars.example terraform/gcp/terraform.tfvars` — set at minimum `project_id`, `secret_key`, `cors_origins`, `host` (placeholder OK first pass), `openrouter_api_key` if chat should work.
4. **Apply:** `cd terraform/gcp && terraform init && terraform apply` (first apply often **20–40+ minutes** for SQL + Redis + networking).
5. **Second pass:** Set `cors_origins` and `host` to `terraform output -raw cloud_run_url` if you used placeholders; apply again.
6. **Migrations:** From a host that can reach **Cloud SQL private IP** (Cloud Shell with VPC, bastion, or proxy), run Alembic per [terraform/gcp/README.md](../../terraform/gcp/README.md).
7. **OAuth:** Google Cloud Console — add Cloud Run URL to **Authorized JavaScript origins** and redirect URIs used by your app / MCP flows.
8. **Smoke:** `curl -sS "$(terraform output -raw cloud_run_url)/health"` — expect DB and Redis connected; test **WebSocket** `/ws/chat` same-origin from the deployed UI.

**Invoker:** `public_invoker` defaults to allowing unauthenticated **ingress** to Cloud Run; the app still enforces auth on protected routes.

---

## Slide 5 — Cloud Run environment (what Terraform wires)

Plain **env** (non-secret), from [main.tf](../../terraform/gcp/main.tf):

| Env var | Source |
|---------|--------|
| `APP_ENV` | `var.app_env` |
| `DEBUG` | `var.debug` |
| `SECURE_COOKIES` | `var.secure_cookies` |
| `CORS_ORIGINS` | `var.cors_origins` |
| `ALLOWED_HOSTS` | `var.allowed_hosts` |
| `HOST` | `var.host` |
| `POSTGRES_HOST` | Cloud SQL **private IP** |
| `POSTGRES_PORT` | `5432` |
| `POSTGRES_USER` / `POSTGRES_DB` | Cloud SQL user/database resources |
| `POSTGRES_SSL_MODE` | `require` |
| `REDIS_HOST` / `REDIS_PORT` / `REDIS_DB` | Memorystore |
| `GOOGLE_CLIENT_ID` | `var.google_client_id` |
| `GOOGLE_OAUTH_SCOPES` | `var.google_oauth_scopes` |
| `GITHUB_CLIENT_ID` | `var.github_client_id` |
| `NOTION_CLIENT_ID` | `var.notion_client_id` |
| `OPENROUTER_DEFAULT_MODEL` | `var.openrouter_default_model` (see docs note: **gpt-4o-mini** default, others fallbacks) |

**Secret Manager** (when corresponding tfvars are non-empty): `SECRET_KEY`, `POSTGRES_PASSWORD`, `OPENROUTER_API_KEY`, `GOOGLE_CLIENT_SECRET`, `GITHUB_CLIENT_SECRET`, `GITHUB_TOKEN`, `NOTION_CLIENT_SECRET`, `NOTION_TOKEN`.

**Outputs:** [outputs.tf](../../terraform/gcp/outputs.tf) — `cloud_run_url`, `cloud_sql_private_ip`, `redis_host`, `artifact_registry_repository`, `cloud_sql_connection_name`, `run_service_account_email`.

---

## Slide 6 — Cost framing (estimates)

Costs depend on region, usage, and sustained discounts. Use these as **planning buckets**, not quotes:

| Line item | Terraform knobs | Notes |
|-----------|-----------------|-------|
| **Cloud SQL** | `cloud_sql_tier` (default `db-f1-micro`) | Private IP; disk autoresize |
| **Memorystore** | `redis_memory_size_gb` | Private Redis |
| **Cloud Run** | `cloud_run_cpu`, `cloud_run_memory`, `min_instances`, `max_instances`, `request_timeout_seconds` | Long timeout for LLM/chat |
| **Egress / logging** | — | Monitor in Cloud Billing |
| **LLM** | OpenRouter account | Outside GCP bill |

---

## Related project-docs

- [overview.md](../development-progress/overview.md) — product overview (updated for GCP + agent roles).
- [tech-stack.md](../development-progress/tech-stack.md) — stack and deployment table.
- [engineering-design.md](../development-progress/engineering-design.md) — deep design + §8/9 production appendix.
