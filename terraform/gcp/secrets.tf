resource "google_secret_manager_secret" "secret_key" {
  secret_id = "${var.service_name}-secret-key"

  replication {
    auto {}
  }

  depends_on = [google_project_service.enabled["secretmanager.googleapis.com"]]
}

resource "google_secret_manager_secret_version" "secret_key" {
  secret      = google_secret_manager_secret.secret_key.id
  secret_data = var.secret_key
}

resource "google_secret_manager_secret" "db_password" {
  secret_id = "${var.service_name}-db-password"

  replication {
    auto {}
  }

  depends_on = [google_project_service.enabled["secretmanager.googleapis.com"]]
}

resource "google_secret_manager_secret_version" "db_password" {
  secret      = google_secret_manager_secret.db_password.id
  secret_data = random_password.db_password.result
}

resource "google_secret_manager_secret" "openrouter" {
  count     = trimspace(var.openrouter_api_key) != "" ? 1 : 0
  secret_id = "${var.service_name}-openrouter-api-key"

  replication {
    auto {}
  }

  depends_on = [google_project_service.enabled["secretmanager.googleapis.com"]]
}

resource "google_secret_manager_secret_version" "openrouter" {
  count       = trimspace(var.openrouter_api_key) != "" ? 1 : 0
  secret      = google_secret_manager_secret.openrouter[0].id
  secret_data = var.openrouter_api_key
}

resource "google_secret_manager_secret" "google_oauth" {
  count     = trimspace(var.google_client_secret) != "" ? 1 : 0
  secret_id = "${var.service_name}-google-oauth-client-secret"

  replication {
    auto {}
  }

  depends_on = [google_project_service.enabled["secretmanager.googleapis.com"]]
}

resource "google_secret_manager_secret_version" "google_oauth" {
  count       = trimspace(var.google_client_secret) != "" ? 1 : 0
  secret      = google_secret_manager_secret.google_oauth[0].id
  secret_data = var.google_client_secret
}

resource "google_secret_manager_secret" "github_client_secret" {
  count     = trimspace(var.github_client_secret) != "" ? 1 : 0
  secret_id = "${var.service_name}-github-client-secret"

  replication {
    auto {}
  }

  depends_on = [google_project_service.enabled["secretmanager.googleapis.com"]]
}

resource "google_secret_manager_secret_version" "github_client_secret" {
  count       = trimspace(var.github_client_secret) != "" ? 1 : 0
  secret      = google_secret_manager_secret.github_client_secret[0].id
  secret_data = var.github_client_secret
}

resource "google_secret_manager_secret" "github_token" {
  count     = trimspace(var.github_token) != "" ? 1 : 0
  secret_id = "${var.service_name}-github-token"

  replication {
    auto {}
  }

  depends_on = [google_project_service.enabled["secretmanager.googleapis.com"]]
}

resource "google_secret_manager_secret_version" "github_token" {
  count       = trimspace(var.github_token) != "" ? 1 : 0
  secret      = google_secret_manager_secret.github_token[0].id
  secret_data = var.github_token
}

resource "google_secret_manager_secret" "notion_client_secret" {
  count     = trimspace(var.notion_client_secret) != "" ? 1 : 0
  secret_id = "${var.service_name}-notion-client-secret"

  replication {
    auto {}
  }

  depends_on = [google_project_service.enabled["secretmanager.googleapis.com"]]
}

resource "google_secret_manager_secret_version" "notion_client_secret" {
  count       = trimspace(var.notion_client_secret) != "" ? 1 : 0
  secret      = google_secret_manager_secret.notion_client_secret[0].id
  secret_data = var.notion_client_secret
}

resource "google_secret_manager_secret" "notion_token" {
  count     = trimspace(var.notion_token) != "" ? 1 : 0
  secret_id = "${var.service_name}-notion-token"

  replication {
    auto {}
  }

  depends_on = [google_project_service.enabled["secretmanager.googleapis.com"]]
}

resource "google_secret_manager_secret_version" "notion_token" {
  count       = trimspace(var.notion_token) != "" ? 1 : 0
  secret      = google_secret_manager_secret.notion_token[0].id
  secret_data = var.notion_token
}
