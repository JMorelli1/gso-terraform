#############################################################
# General account creation and role permission definitions. #
#############################################################

module "service_accounts" {
  source      = "../modules/service_accounts"
  project_id  = var.project_id
  environment = var.environment

  accounts = merge({
    app_runtime = {
      account_id    = "gso-app-runtime"
      display_name  = "GSO future application runtime"
      description   = "Runs application queries and handles manual uploads."
      project_roles = ["roles/bigquery.jobUser"]
    }
    airbyte_ingestion = {
      account_id    = "gso-airbyte-bq-writer"
      display_name  = "gso-airbyte-bq-writer"
      description   = "Allow Airbyte to write data to BigQuery"
      project_roles = ["roles/bigquery.jobUser"]
    }
    airbyte_reader = {
      account_id   = "gso-airbyte-bucket-reader"
      display_name = "gso-airbyte-bucket-reader"
      description  = "Allow Airbyte to read from the ingestion bucket"
    }
    dataform_ci_runner = {
      account_id    = "gso-dataform-ci-runner"
      display_name  = "gso-dataform-ci-runner"
      description   = "Allow GitHub Actions to execute Dataform pipelines in BigQuery"
      project_roles = ["roles/bigquery.jobUser"]
    }
    }, var.environment == "dev" ? {
    image_publisher = {
      account_id   = "gso-image-publisher"
      display_name = "GSO application image publisher"
      description  = "Publishes application images to gso-docker-dev and promotes recorded digests to gso-docker-prod."
    }
  } : {})

  depends_on = [google_project_service.required]
}

###############################################################################################
# Resource specific IAM bindings for the service accounts.                                    #
# These are not project-wide roles, but rather specific to the resources they need to access. #
###############################################################################################

# Airbyte can write to the raw dataset.
resource "google_bigquery_dataset_iam_member" "airbyte_raw_editor" {
  project    = var.project_id
  dataset_id = google_bigquery_dataset.gso_dataset_raw.dataset_id
  role       = "roles/bigquery.dataEditor"
  member     = module.service_accounts.members["airbyte_ingestion"]
}

# Airbyte can read from the ingestion bucket, but cannot write to it.
resource "google_storage_bucket_iam_member" "airbyte_ingestion_reader" {
  bucket = google_storage_bucket.gso-bucket-ingestion.name
  role   = "roles/storage.objectViewer"
  member = module.service_accounts.members["airbyte_reader"]
}

# Airbyte can read from the upload bucket, but cannot write to it.
resource "google_storage_bucket_iam_member" "airbyte_upload_reader" {
  bucket = google_storage_bucket.manual_uploads.name
  role   = "roles/storage.objectViewer"
  member = module.service_accounts.members["airbyte_reader"]
}

# The application runtime service account can read from the reporting dataset.
resource "google_bigquery_dataset_iam_member" "app_reporting_viewer" {
  project    = var.project_id
  dataset_id = google_bigquery_dataset.gso_dataset_reporting.dataset_id
  role       = "roles/bigquery.dataViewer"
  member     = module.service_accounts.members["app_runtime"]
}

# The application runtime service account can write to the manual uploads bucket.
resource "google_storage_bucket_iam_member" "app_upload_creator" {
  bucket = google_storage_bucket.manual_uploads.name
  role   = "roles/storage.objectCreator"
  member = module.service_accounts.members["app_runtime"]
}

# The application runtime service account can read from the manual uploads bucket.
resource "google_storage_bucket_iam_member" "app_upload_viewer" {
  bucket = google_storage_bucket.manual_uploads.name
  role   = "roles/storage.objectViewer"
  member = module.service_accounts.members["app_runtime"]
}

locals {
  analytics_dataset_ids = toset([
    google_bigquery_dataset.gso_dataset_raw.dataset_id,
    google_bigquery_dataset.gso_dataset_cleansed.dataset_id,
    google_bigquery_dataset.gso_dataset_reporting.dataset_id,
  ])
}

# Dataform in CI runs can view and edit data in every analytical dataset
resource "google_bigquery_dataset_iam_member" "dataform_ci_runner" {
  for_each = local.analytics_dataset_ids

  project    = var.project_id
  dataset_id = each.key
  role       = "roles/bigquery.dataEditor"
  member     = module.service_accounts.members["dataform_ci_runner"]
}
