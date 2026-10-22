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
  description = "Future Cloud Run/application identity; no runtime service is deployed now."
}

output "airbyte_ingestion_service_account" {
  value       = module.service_accounts.emails["airbyte_ingestion"]
  description = "Dedicated local Airbyte identity; Terraform does not create a key for it."
}

output "dataform_ci_runner_service_account" {
  value       = module.service_accounts.emails["dataform_ci_runner"]
  description = "Email of the Dataform GitHub Actions CI runner"
}
