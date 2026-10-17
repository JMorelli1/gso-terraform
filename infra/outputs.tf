# Commented out till we agree on the datasets.
# output "raw_dataset_id" {
#   value       = google_bigquery_dataset.gso_dataset.dataset_id
#   description = "Destination dataset for local Airbyte source data."
# }

# output "reporting_dataset_id" {
#   value       = google_bigquery_dataset.reporting.dataset_id
#   description = "Dataset for curated reports and future app reads."
# }

output "manual_uploads_bucket_name" {
  value       = google_storage_bucket.manual_uploads.name
  description = "Private bucket for manual uploads and backups."
}

output "app_runtime_service_account" {
  value       = google_service_account.app_runtime.email
  description = "Future Cloud Run/application identity; no runtime service is deployed now."
}

output "airbyte_ingestion_service_account" {
  value       = google_service_account.airbyte_ingestion.email
  description = "Dedicated local Airbyte identity; Terraform does not create a key for it."
}
