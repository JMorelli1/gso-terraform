########################################################################################
# Python worker (Cloud Run job)                                                        #
#                                                                                      #
# The worker serves no endpoint. Each execution is started with container args         #
# overrides (CLI subcommands), by the Next.js app through the Cloud Run Admin API and, #
# later, by Cloud Scheduler for reconciliation.                                        #
#                                                                                      #
# Runtime identity gso-worker-runtime-<env> can:                                       #
#   - read objects in the manual uploads bucket                                        #
#   - run BigQuery jobs and edit the raw and ODS datasets                              #
#   - compile and invoke Dataform workflows that run as gso-dataform-<env>             #
#   - read its Airbyte API credentials from Secret Manager                             #
########################################################################################

locals {
  worker_job_name            = "gso-worker-${var.environment}"
  worker_dataform_repository = "projects/${var.project_id}/locations/${var.region}/repositories/${local.dataform_repository_name}"

  # Airbyte API credentials, keyed by the env var the worker reads. Values come from sensitive
  # variables (TF_VAR_worker_airbyte_client_id / _secret) and are stored in Terraform state.
  worker_secrets = {
    AIRBYTE_CLIENT_ID     = "gso-worker-airbyte-client-id-${var.environment}"
    AIRBYTE_CLIENT_SECRET = "gso-worker-airbyte-client-secret-${var.environment}"
  }
  # Kept separate from worker_secrets: sensitive values cannot drive for_each.
  worker_secret_values = {
    AIRBYTE_CLIENT_ID     = var.worker_airbyte_client_id
    AIRBYTE_CLIENT_SECRET = var.worker_airbyte_client_secret
  }

  worker_env = merge(
    {
      GCP_PROJECT_ID           = var.project_id
      DATAFORM_REPOSITORY      = local.worker_dataform_repository
      DATAFORM_WORKFLOW_CONFIG = google_dataform_repository_workflow_config.environment.id
      BQ_LOCATION              = var.region
      ODS_DATASET              = google_bigquery_dataset.gso_dataset_ods.dataset_id
      RAW_DATASET              = google_bigquery_dataset.gso_dataset_raw.dataset_id
      # The assertion dataset carries the environment suffix, so the full ID is the most precise prefix.
      DATAFORM_ASSERTION_DATASET_PREFIX = google_bigquery_dataset.dataform_assertions.dataset_id
    },
    var.worker_airbyte_connection_ids == "" ? {} : {
      AIRBYTE_CONNECTION_IDS = var.worker_airbyte_connection_ids
    },
  )
}

####################
# Runtime identity #
####################

# The worker downloads uploaded files but cannot create, overwrite, or delete them.
resource "google_storage_bucket_iam_member" "worker_upload_viewer" {
  bucket = google_storage_bucket.manual_uploads.name
  role   = "roles/storage.objectViewer"
  member = module.service_accounts.members["worker_runtime"]
}

# The worker loads ingested data into raw and records job/validation state in ODS.
resource "google_bigquery_dataset_iam_member" "worker_dataset_editor" {
  for_each = {
    raw = google_bigquery_dataset.gso_dataset_raw.dataset_id
    ods = google_bigquery_dataset.gso_dataset_ods.dataset_id
  }

  project    = var.project_id
  dataset_id = each.value
  role       = "roles/bigquery.dataEditor"
  member     = module.service_accounts.members["worker_runtime"]
}

# Create compilation results, start/cancel workflow invocations, and read their action results.
# Scoped to the shared repository rather than the project. Each environment's state adds its own
# member; the repository itself is owned by the shared_resources_environment state.
resource "google_dataform_repository_iam_member" "worker_editor" {
  provider = google-beta

  project    = var.project_id
  region     = var.region
  repository = local.dataform_repository_name
  role       = "roles/dataform.editor"
  member     = module.service_accounts.members["worker_runtime"]

  depends_on = [google_dataform_repository.shared]
}

# Strict act-as: invocations run as this environment's Dataform runner, so the caller must be able to
# act as it. This also stops the dev worker from invoking prod's workflow (which runs as gso-dataform-prod).
resource "google_service_account_iam_member" "worker_dataform_runner_user" {
  service_account_id = module.service_accounts.names["dataform_runner"]
  role               = "roles/iam.serviceAccountUser"
  member             = module.service_accounts.members["worker_runtime"]
}

resource "google_secret_manager_secret" "worker" {
  for_each = local.worker_secrets

  project   = var.project_id
  secret_id = each.value
  labels    = merge(local.common_labels, { component = "worker" })

  replication {
    auto {}
  }

  depends_on = [google_project_service.required]
}

resource "google_secret_manager_secret_version" "worker" {
  for_each = google_secret_manager_secret.worker

  secret      = each.value.id
  secret_data = local.worker_secret_values[each.key]
}

resource "google_secret_manager_secret_iam_member" "worker_secret_accessor" {
  for_each = google_secret_manager_secret.worker

  project   = var.project_id
  secret_id = each.value.secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = module.service_accounts.members["worker_runtime"]
}

#######
# Job #
#######

resource "google_cloud_run_v2_job" "worker" {
  project             = var.project_id
  location            = var.region
  name                = local.worker_job_name
  deletion_protection = true
  labels              = merge(local.common_labels, { component = "worker" })

  template {
    labels      = merge(local.common_labels, { component = "worker" })
    task_count  = 1
    parallelism = 1

    template {
      service_account = module.service_accounts.emails["worker_runtime"]
      timeout         = "3600s"
      max_retries     = 0

      containers {
        # Public placeholder so the job can be created before any worker image is pushed.
        # Deploy real images with `gcloud run jobs update` (see the image note on this resource).
        image = "us-docker.pkg.dev/cloudrun/container/job:latest"

        resources {
          limits = {
            cpu    = "1"
            memory = "512Mi"
          }
        }

        dynamic "env" {
          for_each = local.worker_env
          content {
            name  = env.key
            value = env.value
          }
        }

        dynamic "env" {
          for_each = google_secret_manager_secret.worker
          content {
            name = env.key
            value_source {
              secret_key_ref {
                secret  = env.value.secret_id
                version = "latest"
              }
            }
          }
        }
      }
    }
  }

  # Terraform creates the job with the placeholder image; images are deployed outside Terraform with:
  #   gcloud run jobs update gso-worker-<env> --region=us-east1 \
  #     --image=us-east1-docker.pkg.dev/<project>/gso-docker-<env>/worker:<tag>
  # Ignore the image (and the client fields gcloud stamps) so applies don't revert a deployed image.
  lifecycle {
    ignore_changes = [
      template[0].template[0].containers[0].image,
      client,
      client_version,
    ]
  }

  depends_on = [
    google_project_service.required["run.googleapis.com"],
    google_service_account_iam_member.application_deployer["worker_runtime"],
    google_secret_manager_secret_iam_member.worker_secret_accessor,
    google_secret_manager_secret_version.worker,
  ]
}

# The Next.js app (frontend_runtime) starts executions with per-run CLI args overrides.
resource "google_cloud_run_v2_job_iam_member" "frontend_worker_executor" {
  project  = google_cloud_run_v2_job.worker.project
  location = google_cloud_run_v2_job.worker.location
  name     = google_cloud_run_v2_job.worker.name
  role     = "roles/run.jobsExecutorWithOverrides"
  member   = module.service_accounts.members["frontend_runtime"]
}

###########
# Outputs #
###########

output "worker_job_name" {
  value       = google_cloud_run_v2_job.worker.name
  description = "Cloud Run job name for the Python worker; pass to jobs.runJob with args overrides."
}

output "worker_job_id" {
  value       = google_cloud_run_v2_job.worker.id
  description = "Full resource name of the worker Cloud Run job."
}

output "worker_runtime_service_account" {
  value       = module.service_accounts.emails["worker_runtime"]
  description = "Runtime identity of the Python worker job."
}
