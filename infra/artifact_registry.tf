locals {
  docker_image_prefix = "${google_artifact_registry_repository.docker.location}-docker.pkg.dev/${google_artifact_registry_repository.docker.project}/${google_artifact_registry_repository.docker.repository_id}"
}

resource "google_artifact_registry_repository" "docker" {
  project       = var.project_id
  location      = var.region
  repository_id = "gso-docker-${var.environment}"
  description   = "GSO Docker images for ${var.environment}."
  format        = "DOCKER"
  mode          = "STANDARD_REPOSITORY"
  labels        = local.common_labels

  lifecycle {
    prevent_destroy = true
  }

  cleanup_policy_dry_run = false
  cleanup_policies {
    id     = "delete-untagged"
    action = "DELETE"
    condition {
      tag_state = "UNTAGGED"
    }
  }
  cleanup_policies {
    id     = "keep-minimum-versions"
    action = "KEEP"
    most_recent_versions {
      package_name_prefixes = ["gso-analytics-dashboard", "gso-data-platform", "worker"]
      keep_count            = 10
    }
  }

  depends_on = [google_project_service.required["artifactregistry.googleapis.com"]]
}
