# Each environment owns only its own service's OAuth settings.
resource "google_iap_settings" "frontend_oauth" {
  name = "projects/${data.google_project.current.number}/iap_web/cloud_run-${var.region}/services/${google_cloud_run_v2_service.frontend.name}"

  access_settings {
    oauth_settings {
      client_id     = var.iap_oauth_client_id
      client_secret = var.iap_oauth_client_secret
    }
  }
}
