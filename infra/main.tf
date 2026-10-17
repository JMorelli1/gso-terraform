locals {
  common_labels = merge(
    {
      application = "gso"
      component   = "data-foundation"
      managed_by  = "terraform"
    },
    var.labels,
  )
}

resource "google_project_service" "required" {
  for_each = toset([
    "bigquery.googleapis.com",
    "iam.googleapis.com",
    "storage.googleapis.com",
  ])

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

# Commenting out till we agree on the datasets.
# resource "google_bigquery_dataset" "gso_dataset" {
#   project                    = var.project_id
#   dataset_id                 = "gso_bigquery_raw_${var.environment}"
#   friendly_name              = "GSO raw source data"
#   description                = "Landing area for unfiltered data from local Airbyte and managed file loads."
#   location                   = var.region
#   delete_contents_on_destroy = false
#   labels                     = local.common_labels

#   default_table_expiration_ms = var.raw_table_expiration_days == 0 ? null : var.raw_table_expiration_days * 24 * 60 * 60 * 1000

#   depends_on = [google_project_service.required]
# }

# resource "google_bigquery_dataset" "reporting" {
#   project                    = var.project_id
#   dataset_id                 = "gso_bigquery_reporting_${var.environment}"
#   friendly_name              = "GSO curated reporting data - ${var.environment}  "
#   description                = "Curated tables and views for the future application and dashboards."
#   location                   = var.region
#   delete_contents_on_destroy = false
#   labels                     = local.common_labels

#   depends_on = [google_project_service.required]
# }

resource "google_storage_bucket" "gso-bucket-ingestion" {
  name                        = "${var.ingestion_bucket_name}-${var.environment}"
  project                     = var.project_id
  location                    = var.region
  storage_class               = "STANDARD"
  force_destroy               = false
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  labels                      = local.common_labels

  versioning {
    enabled = true
  }

  # Retain the current object and remove only superseded versions after 30 days.
  lifecycle_rule {
    action {
      type = "Delete"
    }
    condition {
      days_since_noncurrent_time = 30
    }
  }

  lifecycle_rule {
    action {
      type = "AbortIncompleteMultipartUpload"
    }
    condition {
      age = 7
    }
  }

  depends_on = [google_project_service.required]
}

resource "google_storage_bucket" "manual_uploads" {
  name                        = "${var.uploads_bucket_name}-${var.environment}"
  project                     = var.project_id
  location                    = var.region
  storage_class               = "STANDARD"
  force_destroy               = false
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  labels                      = local.common_labels

  versioning {
    enabled = true
  }

  # Retain the current object and remove only superseded versions after 30 days.
  lifecycle_rule {
    action {
      type = "Delete"
    }
    condition {
      days_since_noncurrent_time = 30
    }
  }

  lifecycle_rule {
    action {
      type = "AbortIncompleteMultipartUpload"
    }
    condition {
      age = 7
    }
  }

  depends_on = [google_project_service.required]
}

resource "google_service_account" "app_runtime" {
  project      = var.project_id
  account_id   = "gso-app-runtime"
  display_name = "GSO future application runtime"

  depends_on = [google_project_service.required]
}

resource "google_service_account" "airbyte_ingestion" {
  project      = var.project_id
  account_id   = "gso-airbyte-bigquery-writer"
  display_name = "gso-airbyte-bigquery-writer"
  description  = "Allow Airbyte to write data to BigQuery"

  depends_on = [google_project_service.required]
}

resource "google_service_account" "airbyte_reader" {
  project      = var.project_id
  account_id   = "gso-airbyte-bucket-reader"
  display_name = "gso-airbyte-bucket-reader"
  description  = "Allow Airbyte to read from the ingestion bucket"

  depends_on = [google_project_service.required]
}

# Airbyte can create query jobs project-wide, but can modify data only in gso_raw.
resource "google_project_iam_member" "airbyte_job_user" {
  project = var.project_id
  role    = "roles/bigquery.jobUser"
  member  = "serviceAccount:${google_service_account.airbyte_ingestion.email}"
}

# Commented out till we agree on the datasets.
# resource "google_bigquery_dataset_iam_member" "airbyte_raw_editor" {
#   project    = var.project_id
#   dataset_id = google_bigquery_dataset.gso_dataset.dataset_id
#   role       = "roles/bigquery.dataEditor"
#   member     = "serviceAccount:${google_service_account.airbyte_ingestion.email}"
# }

# Airbyte can read from the manual uploads bucket, but cannot write to it.
resource "google_storage_bucket_iam_member" "airbyte_ingestion_reader" {
  bucket = google_storage_bucket.gso-bucket-ingestion.name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${google_service_account.airbyte_reader.email}"
}

resource "google_storage_bucket_iam_member" "airbyte_upload_reader" {
  bucket = google_storage_bucket.manual_uploads.name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${google_service_account.airbyte_reader.email}"
}

# The future app may run reporting queries, but cannot read raw data.
resource "google_project_iam_member" "app_job_user" {
  project = var.project_id
  role    = "roles/bigquery.jobUser"
  member  = "serviceAccount:${google_service_account.app_runtime.email}"
}

# Commented out till we agree on the datasets.
# resource "google_bigquery_dataset_iam_member" "app_reporting_viewer" {
#   project    = var.project_id
#   dataset_id = google_bigquery_dataset.reporting.dataset_id
#   role       = "roles/bigquery.dataViewer"
#   member     = "serviceAccount:${google_service_account.app_runtime.email}"
# }

# Object permissions are bucket-scoped; no public principal is ever added.
resource "google_storage_bucket_iam_member" "app_upload_creator" {
  bucket = google_storage_bucket.manual_uploads.name
  role   = "roles/storage.objectCreator"
  member = "serviceAccount:${google_service_account.app_runtime.email}"
}

resource "google_storage_bucket_iam_member" "app_upload_viewer" {
  bucket = google_storage_bucket.manual_uploads.name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${google_service_account.app_runtime.email}"
}
