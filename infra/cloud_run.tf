# resource "google_cloud_run_v2_service" "backend" {
#   project     = var.project_id
#   location    = var.region
#   name        = "gso-data-platform-${var.environment}"
#   ingress     = "INGRESS_TRAFFIC_ALL"
#   iap_enabled = false
#   labels      = merge(local.common_labels, { component = "backend" })
#
#   # Network-reachable, but invocation requires the frontend service identity.
#   invoker_iam_disabled = false
#   deletion_protection  = true
#   template {
#     service_account = module.service_accounts.emails["app_runtime"]
#     containers {
#       image = "${local.docker_image_prefix}/gso-data-platform:<future_image_tag>"
#       resources {
#         limits = {
#           cpu    = "1"
#           memory = "512Mi"
#         }
#         cpu_idle = true
#       }
#       ports {
#         container_port = 8080
#       }
#     }
#     scaling {
#       min_instance_count = 0
#       max_instance_count = 3
#     }
#   }
#
#   // Terraform requires an initial image to create the Cloud Run service,
#   // but we want to be able to update the image through our pipeline without terraform reverting the image version.
#   lifecycle {
#       ignore_changes = [
#       template[0].containers[0].image,
#       ]
#     }
#   depends_on = [
#     google_project_service.required["run.googleapis.com"],
#     google_service_account_iam_member.application_deployer["app_runtime"],
#   ]
# }
#
resource "google_cloud_run_v2_service" "frontend" {
  project              = var.project_id
  location             = var.region
  name                 = "gso-analytics-dashboard-${var.environment}"
  ingress              = "INGRESS_TRAFFIC_ALL"
  iap_enabled          = true
  invoker_iam_disabled = false
  deletion_protection  = true
  labels               = merge(local.common_labels, { component = "frontend" })

  template {
    service_account = module.service_accounts.emails["frontend_runtime"]
    containers {
      image = "${local.docker_image_prefix}/gso-analytics-dashboard:sha-4d48d53fdb8463495cab51b92b34a4713a5de408-40255539726-2"
      resources {
        limits = {
          cpu    = "1"
          memory = "512Mi"
        }
        cpu_idle = true
      }
      ports {
        container_port = 8080
      }
      # env {
      #   name  = "BACKEND_URL"
      #   value = google_cloud_run_v2_service.backend.uri
      # }
    }
    scaling {
      min_instance_count = 0
      max_instance_count = 3
    }
  }

  // Terraform requires an initial image to create the Cloud Run service,
  // but we want to be able to update the image through our pipeline without terraform reverting the image version.
  lifecycle {
    ignore_changes = [
      template[0].containers[0].image,
    ]
  }
  depends_on = [
    google_project_service.required["run.googleapis.com"],
    google_project_service.required["iap.googleapis.com"],
    google_service_account_iam_member.application_deployer["frontend_runtime"],
    # google_cloud_run_v2_service_iam_binding.backend_invoker,
  ]
}
