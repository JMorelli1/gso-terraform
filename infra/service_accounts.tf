data "google_project" "current" {
  project_id = var.project_id
}

#############################################################
# General account creation and role permission definitions. #
#############################################################

module "service_accounts" {
  source      = "../modules/service_accounts"
  project_id  = var.project_id
  environment = var.environment

  accounts = merge({
    frontend_runtime = {
      account_id    = "gso-frontend-runtime"
      display_name  = "GSO frontend runtime"
      description   = "Serves the dashboard without backend data permissions."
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
    airbyte_ga4_reader = {
      account_id   = "gso-airbyte-ga4-reader"
      display_name = "gso-airbyte-ga4-reader"
      description  = "Allow Airbyte to read GA4 data (permissions assigned externally)"
    }
    dataform_ci_runner = {
      account_id    = "gso-dataform-ci-runner"
      display_name  = "gso-dataform-ci-runner"
      description   = "Allow GitHub Actions to execute Dataform pipelines in BigQuery"
      project_roles = ["roles/bigquery.jobUser"]
    }
    dataform_runner = {
      account_id    = "gso-dataform"
      display_name  = "gso-dataform"
      description   = "Runs this environment's Dataform release and workflow configurations in BigQuery"
      project_roles = ["roles/bigquery.jobUser"]
    }
    worker_runtime = {
      account_id    = "gso-worker-runtime"
      display_name  = "GSO worker runtime"
      description   = "Runs the Python worker job: reads uploads, loads raw/ODS data, and invokes Dataform."
      project_roles = ["roles/bigquery.jobUser"]
    }
    }, var.environment == "dev" ? {
    image_publisher = {
      account_id   = "gso-image-publisher"
      display_name = "GSO application image publisher"
      description  = "Publishes application images to gso-docker-dev and promotes recorded digests to gso-docker-prod."
    }
    } : {}, var.worker_schedule_enabled ? {
    worker_scheduler = {
      account_id   = "gso-worker-scheduler"
      display_name = "GSO worker scheduler"
      description  = "Starts the daily Airbyte reporting execution of this environment's worker job."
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
  member     = module.service_accounts.members["frontend_runtime"]
}

# The application runtime service account can read from the cleansed dataset.
# Since reporting is implemented as views off of cleansed, this is required too.
resource "google_bigquery_dataset_iam_member" "app_cleansed_viewer" {
  project    = var.project_id
  dataset_id = google_bigquery_dataset.gso_dataset_cleansed.dataset_id
  role       = "roles/bigquery.dataViewer"
  member     = module.service_accounts.members["frontend_runtime"]
}

# The application runtime service account can write to the manual uploads bucket.
resource "google_storage_bucket_iam_member" "app_upload_creator" {
  bucket = google_storage_bucket.manual_uploads.name
  role   = "roles/storage.objectCreator"
  member = module.service_accounts.members["frontend_runtime"]
}

# The application runtime service account can read from the manual uploads bucket.
resource "google_storage_bucket_iam_member" "app_upload_viewer" {
  bucket = google_storage_bucket.manual_uploads.name
  role   = "roles/storage.objectViewer"
  member = module.service_accounts.members["frontend_runtime"]
}

locals {
  analytics_dataset_ids = toset([
    google_bigquery_dataset.gso_dataset_raw.dataset_id,
    google_bigquery_dataset.gso_dataset_cleansed.dataset_id,
    google_bigquery_dataset.gso_dataset_reporting.dataset_id,
    google_bigquery_dataset.dataform_assertions.dataset_id,
  ])
}

# The Dataform CI runner can edit analytical datasets and write assertion views.
resource "google_bigquery_dataset_iam_member" "dataform_ci_runner" {
  for_each = local.analytics_dataset_ids

  project    = var.project_id
  dataset_id = each.key
  role       = "roles/bigquery.dataEditor"
  member     = module.service_accounts.members["dataform_ci_runner"]
}

# Dataform workflow runs read source data from the raw dataset only.
resource "google_bigquery_dataset_iam_member" "dataform_raw_viewer" {
  project    = var.project_id
  dataset_id = google_bigquery_dataset.gso_dataset_raw.dataset_id
  role       = "roles/bigquery.dataViewer"
  member     = module.service_accounts.members["dataform_runner"]
}

# Dataform workflow runs create and replace tables, views, and assertions in the datasets they target.
resource "google_bigquery_dataset_iam_member" "dataform_target_editor" {
  for_each = toset([
    google_bigquery_dataset.gso_dataset_cleansed.dataset_id,
    google_bigquery_dataset.gso_dataset_reporting.dataset_id,
    google_bigquery_dataset.dataform_assertions.dataset_id,
  ])

  project    = var.project_id
  dataset_id = each.key
  role       = "roles/bigquery.dataEditor"
  member     = module.service_accounts.members["dataform_runner"]
}

# The Dataform service agent mints tokens for the runner when executing workflows (strict act-as mode).
resource "google_service_account_iam_member" "dataform_agent_token_creator" {
  service_account_id = module.service_accounts.names["dataform_runner"]
  role               = "roles/iam.serviceAccountTokenCreator"
  member             = "serviceAccount:${local.dataform_service_agent}"

  depends_on = [google_project_service_identity.dataform]
}

# The deployment identity must be able to act as the runner to attach it to a workflow configuration.
resource "google_service_account_iam_member" "dataform_deployer_act_as" {
  service_account_id = module.service_accounts.names["dataform_runner"]
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:gso-tf-deployer@${var.project_id}.iam.gserviceaccount.com"
}

# Permit the bootstrap deployment identity to attach only the application's runtime identities.
resource "google_service_account_iam_member" "application_deployer" {
  for_each = toset([
    "frontend_runtime",
    "worker_runtime",
  ])
  service_account_id = module.service_accounts.names[each.key]
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:gso-tf-deployer@${var.project_id}.iam.gserviceaccount.com"
}

# Create the IAP service agent once before applying.
resource "google_cloud_run_v2_service_iam_binding" "frontend_iap_invoker" {
  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.frontend.name
  role     = "roles/run.invoker"
  members  = ["serviceAccount:service-${data.google_project.current.number}@gcp-sa-iap.iam.gserviceaccount.com"]
}

resource "google_iap_web_cloud_run_service_iam_binding" "application_users" {
  project                = var.project_id
  location               = var.region
  cloud_run_service_name = google_cloud_run_v2_service.frontend.name
  role                   = "roles/iap.httpsResourceAccessor"
  members = [
    "user:dunsethsamiam@gmail.com",
    "user:morellijames12@gmail.com",
    "user:danielrestrepo429@gmail.com",
    # "user:", Katalli gmail
    # "user:" Bryce gmail
    # Something to look into more. They would need to have a Google Workspace account to manage the IAP access list.
    # "group:google-group@georgiasymphony.org", 
  ]
  depends_on = [google_cloud_run_v2_service_iam_binding.frontend_iap_invoker]
}
