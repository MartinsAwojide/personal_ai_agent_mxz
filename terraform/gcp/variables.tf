variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "region" {
  description = "Region for Cloud Run, Artifact Registry, Cloud SQL, Redis, and VPC connector"
  type        = string
  default     = "us-central1"
}

variable "service_name" {
  description = "Cloud Run service name and Artifact Registry repo id (use lowercase letters, numbers, hyphens)"
  type        = string
  default     = "personal-ai-agent"
}

variable "docker_image_tag" {
  description = "Image tag pushed to Artifact Registry"
  type        = string
  default     = "latest"
}

# --- Secrets (bootstrap into Secret Manager; prefer rotating outside Terraform after first deploy) ---
variable "secret_key" {
  description = "JWT signing secret (32+ bytes); stored in Secret Manager"
  type        = string
  sensitive   = true
}

variable "openrouter_api_key" {
  description = "OpenRouter API key; stored in Secret Manager"
  type        = string
  sensitive   = true
  default     = ""
}

variable "openrouter_default_model" {
  description = "OpenRouter model id; Cloud Run env OPENROUTER_DEFAULT_MODEL (matches backend config)"
  type        = string
  default     = "openai/gpt-4o"
}

variable "google_client_secret" {
  description = "Google OAuth client secret (optional); stored in Secret Manager if non-empty"
  type        = string
  sensitive   = true
  default     = ""
}

# --- Public / non-secret app config ---
variable "google_client_id" {
  description = "Google OAuth Web client ID (must match frontend NEXT_PUBLIC_GOOGLE_CLIENT_ID)"
  type        = string
  default     = ""
}

variable "google_oauth_scopes" {
  description = "Space-separated Google OAuth scopes (Calendar / Gmail MCP)"
  type        = string
  default     = "https://www.googleapis.com/auth/calendar https://www.googleapis.com/auth/gmail.readonly https://www.googleapis.com/auth/gmail.send"
}

variable "github_client_id" {
  description = "GitHub OAuth App client ID (public)"
  type        = string
  default     = ""
}

variable "github_client_secret" {
  description = "GitHub OAuth App client secret; stored in Secret Manager when non-empty"
  type        = string
  sensitive   = true
  default     = ""
}

variable "github_token" {
  description = "GitHub PAT for MCP; stored in Secret Manager when non-empty"
  type        = string
  sensitive   = true
  default     = ""
}

variable "notion_client_id" {
  description = "Notion OAuth client id (public)"
  type        = string
  default     = ""
}

variable "notion_client_secret" {
  description = "Notion OAuth client secret; stored in Secret Manager when non-empty"
  type        = string
  sensitive   = true
  default     = ""
}

variable "notion_token" {
  description = "Notion integration token; stored in Secret Manager when non-empty"
  type        = string
  sensitive   = true
  default     = ""
}

variable "cors_origins" {
  description = "Comma-separated origins for FastAPI CORS (include your Cloud Run URL, e.g. https://xxx.run.app)"
  type        = string
}

variable "allowed_hosts" {
  description = "Comma-separated TrustedHostMiddleware hosts (* allows any)"
  type        = string
  default     = "*"
}

variable "host" {
  description = "Public base URL for OpenRouter HTTP-Referer (e.g. https://your-service-xxxxx.run.app)"
  type        = string
  default     = ""
}

variable "app_env" {
  description = "APP_ENV value"
  type        = string
  default     = "production"
}

variable "debug" {
  description = "DEBUG (should be false in production)"
  type        = bool
  default     = false
}

variable "secure_cookies" {
  description = "SECURE_COOKIES (true on HTTPS Cloud Run)"
  type        = bool
  default     = true
}

# --- Cloud SQL ---
variable "db_name" {
  description = "Postgres database name"
  type        = string
  default     = "personal_ai_agent"
}

variable "db_user" {
  description = "Postgres application user name"
  type        = string
  default     = "app"
}

variable "cloud_sql_tier" {
  description = "Cloud SQL machine tier (e.g. db-f1-micro for dev)"
  type        = string
  default     = "db-f1-micro"
}

# --- Redis ---
variable "redis_memory_size_gb" {
  description = "Memorystore Redis capacity (GB)"
  type        = number
  default     = 1
}

# --- Cloud Run ---
variable "cloud_run_cpu" {
  description = "Cloud Run CPU limit"
  type        = string
  default     = "2"
}

variable "cloud_run_memory" {
  description = "Cloud Run memory limit"
  type        = string
  default     = "2Gi"
}

variable "min_instances" {
  description = "Minimum Cloud Run instances (1 reduces cold starts / WS flakes; costs more)"
  type        = number
  default     = 0
}

variable "max_instances" {
  description = "Maximum Cloud Run instances"
  type        = number
  default     = 3
}

variable "request_timeout_seconds" {
  description = "HTTP request timeout (long chat / LLM). Max 3600 for Cloud Run."
  type        = number
  default     = 3600
}

variable "public_invoker" {
  description = "If true, grant roles/run.invoker to allUsers (app enforces auth). Set false to use IAP or manual principals only."
  type        = bool
  default     = true
}
