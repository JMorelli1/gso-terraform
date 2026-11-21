output "image_publishing_service_account" {
  value       = try(module.service_accounts.emails["image_publisher"], null)
  description = "Development image publisher email for google-github-actions/auth; absent in production."
}

output "image_publishing_workload_identity_provider" {
  value       = try(google_iam_workload_identity_pool_provider.image_publishing[0].name, null)
  description = "Full GitHub OIDC provider resource name for development image publishing; absent in production."
}

output "docker_repository_id" {
  value       = google_artifact_registry_repository.docker.repository_id
  description = "Artifact Registry repository for this environment's Docker images."
}

output "docker_registry_hostname" {
  value       = "${google_artifact_registry_repository.docker.location}-docker.pkg.dev"
  description = "Hostname to configure with gcloud auth configure-docker."
}

output "docker_repository_url" {
  value       = local.docker_image_prefix
  description = "Docker image path prefix; append /IMAGE:TAG when tagging and pushing."
}

output "raw_dataset_id" {
  value       = google_bigquery_dataset.gso_dataset_raw.dataset_id
  description = "Destination dataset for local Airbyte source data."
}

output "cleansed_dataset_id" {
  value       = google_bigquery_dataset.gso_dataset_cleansed.dataset_id
  description = "Destination dataset for local Airbyte source data."
}

output "reporting_dataset_id" {
  value       = google_bigquery_dataset.gso_dataset_reporting.dataset_id
  description = "Dataset for curated reports and future app reads."
}

output "manual_uploads_bucket_name" {
  value       = google_storage_bucket.manual_uploads.name
  description = "Private bucket for manual uploads and backups."
}

output "app_runtime_service_account" {
  value       = module.service_accounts.emails["app_runtime"]
  description = "Cloud Run backend identity for BigQuery queries and manual uploads."
}

output "frontend_runtime_service_account" {
  value       = module.service_accounts.emails["frontend_runtime"]
  description = "Cloud Run frontend identity permitted to invoke the backend."
}

output "airbyte_ingestion_service_account" {
  value       = module.service_accounts.emails["airbyte_ingestion"]
  description = "Dedicated local Airbyte identity; Terraform does not create a key for it."
}

output "dataform_ci_runner_service_account" {
  value       = module.service_accounts.emails["dataform_ci_runner"]
  description = "Email of the Dataform GitHub Actions CI runner"
}

output "dataform_runner_service_account" {
  value       = module.service_accounts.emails["dataform_runner"]
  description = "Identity that this environment's Dataform workflow configuration runs as."
}

output "dataform_workflow_config" {
  value       = google_dataform_repository_workflow_config.environment.id
  description = "Dataform workflow configuration for this environment."
}

output "application_url" {
  value       = google_cloud_run_v2_service.frontend.uri
  description = "IAP-protected Next.js URL."
}
