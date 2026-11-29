resource "google_cloud_run_v2_job_iam_member" "worker_scheduler_executor" {
  count = var.worker_schedule_enabled ? 1 : 0

  project  = google_cloud_run_v2_job.worker.project
  location = google_cloud_run_v2_job.worker.location
  name     = google_cloud_run_v2_job.worker.name
  role     = "roles/run.jobsExecutorWithOverrides"
  member   = module.service_accounts.members["worker_scheduler"]
}

resource "google_service_account_iam_member" "worker_scheduler_deployer" {
  count = var.worker_schedule_enabled ? 1 : 0

  service_account_id = module.service_accounts.names["worker_scheduler"]
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:gso-tf-deployer@${var.project_id}.iam.gserviceaccount.com"
}

resource "google_cloud_scheduler_job" "worker_daily" {
  count = var.worker_schedule_enabled ? 1 : 0

  project     = google_cloud_run_v2_job.worker.project
  region      = google_cloud_run_v2_job.worker.location
  name        = "gso-worker-daily-${var.environment}"
  description = "Report Airbyte syncs and refresh Dataform through the Cloud Run worker."
  schedule    = "0 1 * * *"
  time_zone   = "Etc/GMT+5"

  retry_config {
    retry_count        = 0
    max_retry_duration = "0s"
  }

  http_target {
    uri         = "https://run.googleapis.com/v2/${google_cloud_run_v2_job.worker.id}:run"
    http_method = "POST"
    headers     = { "Content-Type" = "application/json" }
    body = base64encode(jsonencode({
      overrides = {
        containerOverrides = [{ args = ["report_airbyte"] }]
      }
    }))

    oauth_token {
      service_account_email = module.service_accounts.emails["worker_scheduler"]
      scope                 = "https://www.googleapis.com/auth/cloud-platform"
    }
  }

  depends_on = [
    google_project_service.required["cloudscheduler.googleapis.com"],
    google_cloud_run_v2_job_iam_member.worker_scheduler_executor,
    google_service_account_iam_member.worker_scheduler_deployer,
  ]
}
