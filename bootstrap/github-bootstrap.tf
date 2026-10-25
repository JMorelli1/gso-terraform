# Bootstrap manages federation and IAM, so use a separate identity from infra.
resource "google_service_account" "terraform_bootstrap" {
  project      = var.project_id
  account_id   = "gso-tf-bootstrap"
  display_name = "GSO Terraform GitHub Actions bootstrap"

  depends_on = [google_project_service.required]
}

resource "google_iam_workload_identity_pool" "github_bootstrap" {
  project                   = var.project_id
  workload_identity_pool_id = "gso-github-bootstrap"
  display_name              = "GSO GitHub bootstrap"
  description               = "OIDC federation for the main-branch bootstrap workflow."
}

resource "google_iam_workload_identity_pool_provider" "github_bootstrap" {
  project                            = var.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.github_bootstrap.workload_identity_pool_id
  workload_identity_pool_provider_id = "github-oidc"
  display_name                       = "GH Actions bootstrap provider"
  attribute_condition                = "assertion.repository == '${var.github_repository}' && assertion.ref == 'refs/heads/main' && assertion.environment == 'bootstrap' && assertion.workflow_ref == '${var.github_repository}/.github/workflows/tf-bootstrap.yml@refs/heads/main' && assertion.event_name == 'workflow_dispatch'"

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.repository" = "assertion.repository"
  }

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account_iam_member" "bootstrap_workload_identity_user" {
  service_account_id = google_service_account.terraform_bootstrap.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github_bootstrap.name}/attribute.repository/${var.github_repository}"

  depends_on = [google_iam_workload_identity_pool_provider.github_bootstrap]
}

resource "google_project_iam_member" "terraform_bootstrap" {
  for_each = toset([
    "roles/iam.roleAdmin",
    "roles/iam.serviceAccountAdmin",
    "roles/iam.workloadIdentityPoolAdmin",
    "roles/resourcemanager.projectIamAdmin",
    "roles/serviceusage.serviceUsageAdmin",
    "roles/storage.admin",
  ])

  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.terraform_bootstrap.email}"
}
