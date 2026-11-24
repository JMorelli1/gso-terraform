locals {
  image_publishing_enabled    = var.environment == "dev"
  image_publishing_repository = "Radioactive-Link/gso-analytics-dashboard"
  data_platform_repository    = "Radioactive-Link/gso-data-platform"
}

resource "google_iam_workload_identity_pool" "image_publishing" {
  count = local.image_publishing_enabled ? 1 : 0

  project                   = var.project_id
  workload_identity_pool_id = "gso-github-publish-dev"
  display_name              = "GSO development image publishing"
  description               = "GitHub Actions federation for development image publishing."

  depends_on = [google_project_service.required]
}

resource "google_iam_workload_identity_pool_provider" "image_publishing" {
  count = local.image_publishing_enabled ? 1 : 0

  project                            = var.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.image_publishing[0].workload_identity_pool_id
  workload_identity_pool_provider_id = "github-oidc"
  display_name                       = "GitHub application publishing"
  attribute_condition                = "(assertion.repository == '${local.image_publishing_repository}' && assertion.ref == 'refs/heads/dev') || (assertion.repository == '${local.data_platform_repository}' && assertion.ref in ['refs/heads/dev', 'refs/heads/main'])"

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.repository" = "assertion.repository"
  }

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account_iam_member" "image_publishing" {
  count = local.image_publishing_enabled ? 1 : 0

  service_account_id = module.service_accounts.names["image_publisher"]
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.image_publishing[0].name}/attribute.repository/${local.image_publishing_repository}"

  depends_on = [google_iam_workload_identity_pool_provider.image_publishing]
}

resource "google_service_account_iam_member" "data_platform_image_publishing" {
  count = local.image_publishing_enabled ? 1 : 0

  service_account_id = module.service_accounts.names["image_publisher"]
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.image_publishing[0].name}/attribute.repository/${local.data_platform_repository}"

  depends_on = [google_iam_workload_identity_pool_provider.image_publishing]
}

resource "google_artifact_registry_repository_iam_member" "image_publisher" {
  count = local.image_publishing_enabled ? 1 : 0

  project    = google_artifact_registry_repository.docker.project
  location   = google_artifact_registry_repository.docker.location
  repository = google_artifact_registry_repository.docker.repository_id
  role       = "roles/artifactregistry.writer"
  member     = module.service_accounts.members["image_publisher"]

  lifecycle {
    precondition {
      condition     = var.region == "us-east1"
      error_message = "Development image publishing requires gso-docker-dev in us-east1."
    }
  }
}

# GitHub can update the existing dev frontend and attach its runtime identity.
resource "google_cloud_run_v2_service_iam_member" "frontend_image_deployer" {
  count = local.image_publishing_enabled ? 1 : 0

  project  = google_cloud_run_v2_service.frontend.project
  location = google_cloud_run_v2_service.frontend.location
  name     = google_cloud_run_v2_service.frontend.name
  role     = "roles/run.developer"
  member   = module.service_accounts.members["image_publisher"]
}

resource "google_service_account_iam_member" "frontend_image_deployer" {
  count = local.image_publishing_enabled ? 1 : 0

  service_account_id = module.service_accounts.names["frontend_runtime"]
  role               = "roles/iam.serviceAccountUser"
  member             = module.service_accounts.members["image_publisher"]
}

# Production grants the same account permission to copy tested images into prod.
# Its development writer grant also includes the download access needed for copying.
# The account is managed in the dev state and must exist before applying prod.
# Skipped in a prod-only deployment (shared_resources_environment = "prod"), where no dev state exists.
resource "google_artifact_registry_repository_iam_member" "image_promoter" {
  count = var.environment == "prod" && var.shared_resources_environment == "dev" ? 1 : 0

  project    = google_artifact_registry_repository.docker.project
  location   = google_artifact_registry_repository.docker.location
  repository = google_artifact_registry_repository.docker.repository_id
  role       = "roles/artifactregistry.writer"
  member     = "serviceAccount:gso-image-publisher-dev@${var.project_id}.iam.gserviceaccount.com"

  lifecycle {
    precondition {
      condition     = var.region == "us-east1"
      error_message = "Image promotion requires gso-docker-prod in us-east1."
    }
  }
}
