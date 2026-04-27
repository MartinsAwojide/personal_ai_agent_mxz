locals {
  image = "${var.region}-docker.pkg.dev/${var.project_id}/${var.service_name}/${var.service_name}:${var.docker_image_tag}"

  enabled_apis = toset([
    "run.googleapis.com",
    "artifactregistry.googleapis.com",
    "cloudbuild.googleapis.com",
    "compute.googleapis.com",
    "vpcaccess.googleapis.com",
    "servicenetworking.googleapis.com",
    "sqladmin.googleapis.com",
    "redis.googleapis.com",
    "secretmanager.googleapis.com",
    "iam.googleapis.com",
  ])
}

resource "google_service_account" "run" {
  account_id   = substr(replace(var.service_name, "-", ""), 0, 28)
  display_name = "${var.service_name} Cloud Run"
  project      = var.project_id
}

resource "google_project_service" "enabled" {
  for_each           = local.enabled_apis
  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

provider "google" {
  project = var.project_id
  region  = var.region
}

data "google_client_config" "default" {}

provider "docker" {
  registry_auth {
    address  = "${var.region}-docker.pkg.dev"
    username = "oauth2accesstoken"
    password = data.google_client_config.default.access_token
  }
}

resource "google_artifact_registry_repository" "app" {
  location      = var.region
  repository_id = var.service_name
  format        = "DOCKER"
  description   = "personal-ai-agent container images"

  depends_on = [google_project_service.enabled]
}

resource "docker_image" "app" {
  name = local.image

  build {
    context    = "${path.module}/../.."
    dockerfile = "Dockerfile"
    platform   = "linux/amd64"
    no_cache   = false
  }

  depends_on = [
    google_project_service.enabled,
    google_artifact_registry_repository.app,
  ]
}

resource "docker_registry_image" "app" {
  name = docker_image.app.name

  depends_on = [
    google_artifact_registry_repository.app,
    docker_image.app,
  ]
}

resource "google_secret_manager_secret_iam_member" "run_secret_key" {
  project   = var.project_id
  secret_id = google_secret_manager_secret.secret_key.secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.run.email}"
}

resource "google_secret_manager_secret_iam_member" "run_db_password" {
  project   = var.project_id
  secret_id = google_secret_manager_secret.db_password.secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.run.email}"
}

resource "google_secret_manager_secret_iam_member" "run_openrouter" {
  count     = length(google_secret_manager_secret.openrouter) > 0 ? 1 : 0
  project   = var.project_id
  secret_id = google_secret_manager_secret.openrouter[0].secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.run.email}"
}

resource "google_secret_manager_secret_iam_member" "run_google_oauth" {
  count     = length(google_secret_manager_secret.google_oauth) > 0 ? 1 : 0
  project   = var.project_id
  secret_id = google_secret_manager_secret.google_oauth[0].secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.run.email}"
}

resource "google_secret_manager_secret_iam_member" "run_github_client_secret" {
  count     = length(google_secret_manager_secret.github_client_secret) > 0 ? 1 : 0
  project   = var.project_id
  secret_id = google_secret_manager_secret.github_client_secret[0].secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.run.email}"
}

resource "google_secret_manager_secret_iam_member" "run_github_token" {
  count     = length(google_secret_manager_secret.github_token) > 0 ? 1 : 0
  project   = var.project_id
  secret_id = google_secret_manager_secret.github_token[0].secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.run.email}"
}

resource "google_secret_manager_secret_iam_member" "run_notion_client_secret" {
  count     = length(google_secret_manager_secret.notion_client_secret) > 0 ? 1 : 0
  project   = var.project_id
  secret_id = google_secret_manager_secret.notion_client_secret[0].secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.run.email}"
}

resource "google_secret_manager_secret_iam_member" "run_notion_token" {
  count     = length(google_secret_manager_secret.notion_token) > 0 ? 1 : 0
  project   = var.project_id
  secret_id = google_secret_manager_secret.notion_token[0].secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.run.email}"
}

resource "google_cloud_run_v2_service" "app" {
  name     = var.service_name
  location = var.region
  project  = var.project_id

  ingress = "INGRESS_TRAFFIC_ALL"

  template {
    service_account                  = google_service_account.run.email
    execution_environment            = "EXECUTION_ENVIRONMENT_GEN2"
    timeout                          = "${var.request_timeout_seconds}s"
    max_instance_request_concurrency = 40

    scaling {
      min_instance_count = var.min_instances
      max_instance_count = var.max_instances
    }

    vpc_access {
      connector = google_vpc_access_connector.connector.id
      egress    = "PRIVATE_RANGES_ONLY"
    }

    containers {
      image = docker_image.app.name

      ports {
        container_port = 8000
      }

      resources {
        limits = {
          cpu    = var.cloud_run_cpu
          memory = var.cloud_run_memory
        }
        cpu_idle = var.min_instances > 0 ? false : true
      }

      env {
        name  = "APP_ENV"
        value = var.app_env
      }
      env {
        name  = "DEBUG"
        value = tostring(var.debug)
      }
      env {
        name  = "SECURE_COOKIES"
        value = tostring(var.secure_cookies)
      }
      env {
        name  = "CORS_ORIGINS"
        value = var.cors_origins
      }
      env {
        name  = "ALLOWED_HOSTS"
        value = var.allowed_hosts
      }
      env {
        name  = "HOST"
        value = var.host
      }
      env {
        name  = "POSTGRES_HOST"
        value = google_sql_database_instance.postgres.private_ip_address
      }
      env {
        name  = "POSTGRES_PORT"
        value = "5432"
      }
      env {
        name  = "POSTGRES_USER"
        value = google_sql_user.app.name
      }
      env {
        name  = "POSTGRES_DB"
        value = google_sql_database.app.name
      }
      env {
        name  = "POSTGRES_SSL_MODE"
        value = "require"
      }
      env {
        name  = "REDIS_HOST"
        value = google_redis_instance.cache.host
      }
      env {
        name  = "REDIS_PORT"
        value = tostring(google_redis_instance.cache.port)
      }
      env {
        name  = "REDIS_DB"
        value = "0"
      }
      env {
        name  = "GOOGLE_CLIENT_ID"
        value = var.google_client_id
      }
      env {
        name  = "GOOGLE_OAUTH_SCOPES"
        value = var.google_oauth_scopes
      }
      env {
        name  = "GITHUB_CLIENT_ID"
        value = var.github_client_id
      }
      env {
        name  = "NOTION_CLIENT_ID"
        value = var.notion_client_id
      }

      env {
        name = "SECRET_KEY"
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.secret_key.name
            version = "latest"
          }
        }
      }

      env {
        name = "POSTGRES_PASSWORD"
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.db_password.name
            version = "latest"
          }
        }
      }

      dynamic "env" {
        for_each = length(google_secret_manager_secret.openrouter) > 0 ? [1] : []
        content {
          name = "OPENROUTER_API_KEY"
          value_source {
            secret_key_ref {
              secret  = google_secret_manager_secret.openrouter[0].name
              version = "latest"
            }
          }
        }
      }

      env {
        name  = "OPENROUTER_DEFAULT_MODEL"
        value = var.openrouter_default_model
      }

      dynamic "env" {
        for_each = length(google_secret_manager_secret.google_oauth) > 0 ? [1] : []
        content {
          name = "GOOGLE_CLIENT_SECRET"
          value_source {
            secret_key_ref {
              secret  = google_secret_manager_secret.google_oauth[0].name
              version = "latest"
            }
          }
        }
      }

      dynamic "env" {
        for_each = length(google_secret_manager_secret.github_client_secret) > 0 ? [1] : []
        content {
          name = "GITHUB_CLIENT_SECRET"
          value_source {
            secret_key_ref {
              secret  = google_secret_manager_secret.github_client_secret[0].name
              version = "latest"
            }
          }
        }
      }

      dynamic "env" {
        for_each = length(google_secret_manager_secret.github_token) > 0 ? [1] : []
        content {
          name = "GITHUB_TOKEN"
          value_source {
            secret_key_ref {
              secret  = google_secret_manager_secret.github_token[0].name
              version = "latest"
            }
          }
        }
      }

      dynamic "env" {
        for_each = length(google_secret_manager_secret.notion_client_secret) > 0 ? [1] : []
        content {
          name = "NOTION_CLIENT_SECRET"
          value_source {
            secret_key_ref {
              secret  = google_secret_manager_secret.notion_client_secret[0].name
              version = "latest"
            }
          }
        }
      }

      dynamic "env" {
        for_each = length(google_secret_manager_secret.notion_token) > 0 ? [1] : []
        content {
          name = "NOTION_TOKEN"
          value_source {
            secret_key_ref {
              secret  = google_secret_manager_secret.notion_token[0].name
              version = "latest"
            }
          }
        }
      }
    }
  }

  depends_on = [
    google_project_service.enabled,
    docker_registry_image.app,
    google_sql_database_instance.postgres,
    google_sql_user.app,
    google_sql_database.app,
    google_redis_instance.cache,
    google_secret_manager_secret_version.secret_key,
    google_secret_manager_secret_version.db_password,
    google_vpc_access_connector.connector,
    google_secret_manager_secret_iam_member.run_secret_key,
    google_secret_manager_secret_iam_member.run_db_password,
    google_secret_manager_secret_iam_member.run_openrouter,
    google_secret_manager_secret_iam_member.run_google_oauth,
    google_secret_manager_secret_iam_member.run_github_client_secret,
    google_secret_manager_secret_iam_member.run_github_token,
    google_secret_manager_secret_iam_member.run_notion_client_secret,
    google_secret_manager_secret_iam_member.run_notion_token,
  ]
}

resource "google_cloud_run_v2_service_iam_member" "public_invoker" {
  count    = var.public_invoker ? 1 : 0
  project  = google_cloud_run_v2_service.app.project
  location = google_cloud_run_v2_service.app.location
  name     = google_cloud_run_v2_service.app.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}
