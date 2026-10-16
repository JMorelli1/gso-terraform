locals {
  common_labels = merge(
    {
      application = "gso"
      component   = "terraform-state"
      managed_by  = "terraform"
    },
    var.labels,
  )
}

# This API is needed before Terraform can enable the Storage API below.
resource "google_project_service" "service_usage" {
  project            = var.project_id
  service            = "serviceusage.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "required" {
  for_each = toset([
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "sts.googleapis.com",
    "storage.googleapis.com",
  ])

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false

  depends_on = [google_project_service.service_usage]
}

# Keep bootstrap state in a separate prefix after the first local apply.
resource "google_storage_bucket" "terraform_state" {
  name                        = var.state_bucket_name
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

  lifecycle_rule {
    action {
      type = "Delete"
    }
    condition {
      num_newer_versions = 5
    }
  }

  depends_on = [google_project_service.required]
}

resource "google_service_account" "terraform_plan" {
  project      = var.project_id
  account_id   = "gso-tf-plan"
  display_name = "GSO Terraform pull-request plan"

  depends_on = [google_project_service.required]
}

resource "google_service_account" "terraform_deployer" {
  project      = var.project_id
  account_id   = "gso-tf-deployer"
  display_name = "GSO Terraform GitHub Actions deployer"

  depends_on = [google_project_service.required]
}

# Separate pools prevent a pull-request plan token from impersonating the apply identity.
resource "google_iam_workload_identity_pool" "github_plan" {
  project                   = var.project_id
  workload_identity_pool_id = "gso-github-plan"
  display_name              = "GSO GitHub pull-request plans"
  description               = "OIDC federation for plans from the configured GitHub repository."
}

resource "google_iam_workload_identity_pool_provider" "github_plan" {
  project                            = var.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.github_plan.workload_identity_pool_id
  workload_identity_pool_provider_id = "github-oidc"
  display_name                       = "GitHub Actions plan provider"
  attribute_condition                = "assertion.repository == '${var.github_repository}'"

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.repository" = "assertion.repository"
  }

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_iam_workload_identity_pool" "github_deploy" {
  project                   = var.project_id
  workload_identity_pool_id = "gso-github-deploy"
  display_name              = "GSO GitHub protected deployments"
  description               = "OIDC federation for protected deployment runs from the configured GitHub repository."
}

resource "google_iam_workload_identity_pool_provider" "github_deploy" {
  project                            = var.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.github_deploy.workload_identity_pool_id
  workload_identity_pool_provider_id = "github-oidc"
  display_name                       = "GitHub Actions deploy provider"
  attribute_condition                = "assertion.repository == '${var.github_repository}' && ((assertion.ref == 'refs/heads/develop' && assertion.environment == 'development') || (assertion.ref == 'refs/heads/main' && assertion.environment == 'production'))"

  attribute_mapping = {
    "google.subject"        = "assertion.sub"
    "attribute.repository"  = "assertion.repository"
    "attribute.ref"         = "assertion.ref"
    "attribute.environment" = "assertion.environment"
  }

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account_iam_member" "plan_workload_identity_user" {
  service_account_id = google_service_account.terraform_plan.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github_plan.name}/attribute.repository/${var.github_repository}"

  depends_on = [google_iam_workload_identity_pool_provider.github_plan]
}

resource "google_service_account_iam_member" "deployer_workload_identity_user" {
  service_account_id = google_service_account.terraform_deployer.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github_deploy.name}/attribute.repository/${var.github_repository}"

  depends_on = [google_iam_workload_identity_pool_provider.github_deploy]
}

# Pull-request plans use the existing state but do not refresh or write it.
resource "google_storage_bucket_iam_member" "plan_state_reader" {
  bucket = google_storage_bucket.terraform_state.name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${google_service_account.terraform_plan.email}"
}

resource "google_storage_bucket_iam_member" "deployer_state_writer" {
  bucket = google_storage_bucket.terraform_state.name
  role   = "roles/storage.objectAdmin"
  member = "serviceAccount:${google_service_account.terraform_deployer.email}"
}

# These are scoped to this project and deliberately avoid the wider scoped roles like Owner and Editor roles.
resource "google_project_iam_member" "terraform_deployer" {
  for_each = var.terraform_deployer_roles

  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.terraform_deployer.email}"
}
