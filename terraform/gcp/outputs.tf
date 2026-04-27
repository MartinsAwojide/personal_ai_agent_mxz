output "cloud_run_url" {
  description = "HTTPS URL of the Cloud Run service (set HOST and CORS_ORIGINS to this value, then redeploy if needed)"
  value       = google_cloud_run_v2_service.app.uri
}

output "artifact_registry_repository" {
  description = "Docker repository for manual pushes (if not using Terraform docker build)"
  value       = "${var.region}-docker.pkg.dev/${var.project_id}/${var.service_name}"
}

output "cloud_sql_connection_name" {
  description = "Cloud SQL instance connection name (for Cloud SQL Auth Proxy / migrations from CI)"
  value       = google_sql_database_instance.postgres.connection_name
}

output "cloud_sql_private_ip" {
  description = "Private IP used by the app as POSTGRES_HOST"
  value       = google_sql_database_instance.postgres.private_ip_address
}

output "redis_host" {
  description = "Memorystore Redis host (private)"
  value       = google_redis_instance.cache.host
}

output "run_service_account_email" {
  description = "Cloud Run runtime service account"
  value       = google_service_account.run.email
}
