resource "google_bigquery_dataset" "gso_dataset_raw" {
  project                    = var.project_id
  dataset_id                 = "gso_bigquery_raw_${var.environment}"
  friendly_name              = "GSO raw source data - ${var.environment}"
  description                = "Landing area for unfiltered data from local Airbyte and managed file loads."
  location                   = var.region
  delete_contents_on_destroy = false
  labels                     = local.common_labels

  default_table_expiration_ms = var.raw_table_expiration_days == 0 ? null : var.raw_table_expiration_days * 24 * 60 * 60 * 1000

  depends_on = [google_project_service.required]
}

resource "google_bigquery_dataset" "gso_dataset_cleansed" {
  project                    = var.project_id
  dataset_id                 = "gso_bigquery_cleansed_${var.environment}"
  friendly_name              = "GSO cleansed source data - ${var.environment}"
  description                = "Landing area for filtered and transformed data from local Airbyte and managed file loads."
  location                   = var.region
  delete_contents_on_destroy = false
  labels                     = local.common_labels

  default_table_expiration_ms = var.raw_table_expiration_days == 0 ? null : var.raw_table_expiration_days * 24 * 60 * 60 * 1000

  depends_on = [google_project_service.required]
}

resource "google_bigquery_dataset" "gso_dataset_reporting" {
  project                    = var.project_id
  dataset_id                 = "gso_bigquery_reporting_${var.environment}"
  friendly_name              = "GSO reporting data - ${var.environment}  "
  description                = "Curated tables and views for the future application and dashboards."
  location                   = var.region
  delete_contents_on_destroy = false
  labels                     = local.common_labels

  depends_on = [google_project_service.required]
}

resource "google_bigquery_dataset" "gso_dataset_ods" {
  project                     = var.project_id
  dataset_id                  = "gso_bigquery_ods_${var.environment}"
  friendly_name               = "GSO operational data store - ${var.environment}"
  description                 = "Operational data for the platform itself i.e. ingestion and validation job runs, used for monitoring and the dashboard API."
  location                    = var.region
  delete_contents_on_destroy  = false
  labels                      = local.common_labels

  depends_on = [google_project_service.required]
}