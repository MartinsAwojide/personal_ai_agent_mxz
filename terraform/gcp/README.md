# GCP Terraform (personal-ai-agent)

Provisions **VPC**, **Cloud SQL (PostgreSQL, private IP)**, **Memorystore Redis**, **Secret Manager** secrets, **Artifact Registry**, optional **local Docker build + push**, and **Cloud Run (gen2)** with long request timeout for chat / LLM and **VPC egress** for private DB and Redis.

## Prerequisites

1. **GCP project** with billing enabled.
2. **Tooling**: Terraform `>= 1.5`, Docker, `gcloud` CLI.
3. **Auth** (for Terraform Google provider and Docker push to Artifact Registry):

   ```bash
   gcloud auth login
   gcloud auth application-default login
   gcloud config set project YOUR_PROJECT_ID
   ```

4. **Copy variables**:

   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

   Edit `terraform.tfvars`. Set `secret_key`, `cors_origins`, `host` (you can use a placeholder URL, run `terraform apply` once, then set `cors_origins` / `host` to the printed `cloud_run_url` and apply again).

5. **OpenRouter**: set `openrouter_api_key` or the app will start but chat completions will fail.

## Apply

From this directory:

```bash
terraform init
terraform apply
```

The first `apply` can take **20–40+ minutes** (Cloud SQL + Redis + networking).

**Docker build**: the `docker_image` resource builds from the **repository root** (`../..`) using the root `Dockerfile`. Ensure Docker is running and you have enough disk/RAM.

## After apply

1. **Migrations** (from a machine that can reach the Cloud SQL private IP, e.g. Cloud Shell with VPC access or a bastion):

   ```bash
   export DATABASE_URL="postgresql+psycopg2://USER:PASS@PRIVATE_IP:5432/DB?sslmode=require"
   cd backend && uv run alembic upgrade head
   ```

   Use values from Terraform outputs / Secret Manager for the DB user password (`db_password` secret) and `cloud_sql_private_ip`.

2. **Google OAuth**: add your **Cloud Run HTTPS URL** to authorized JavaScript origins and redirect URIs for your OAuth client. MCP OAuth flows use redirect URIs you pass from the UI; they must match the provider console.

3. **Smoke tests**

   - `curl -sS "$(terraform output -raw cloud_run_url)/health"` — expect DB `connected`, Redis `connected`.
   - Open the service URL in a browser; sign in; confirm **WebSocket** `/ws/chat` works same-origin.

## Notes

- **Invokers**: default `public_invoker = true` grants `roles/run.invoker` to `allUsers`; the app still enforces JWT/cookies on protected routes.
- **Secrets**: `secret_key`, generated DB password, and optional OpenRouter / Google client secrets are stored in **Secret Manager**; versions are created by Terraform (sensitive values appear in state — rotate after bootstrap if required by your policy).
- **PORT**: the container listens on **`${PORT:-8000}`**; Cloud Run is configured with **container port 8000** so `PORT` matches the image.
- **CORS**: `allow_credentials=true` in the app — `CORS_ORIGINS` must list real origins (not `*`) when browsers call cross-origin; same-origin Cloud Run hosting avoids this for first-party traffic.

## Destroy

```bash
terraform destroy
```

Disable deletion protection on Cloud SQL in `cloudsql.tf` if you enabled it for production.
