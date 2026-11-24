locals {
  ref_map = {
    dev  = "dev"
    prod = "main"
  }
  github_ref = local.ref_map[var.environment]

  # The pool and provider are shared, so only one state owns them (see owns_shared_resources).
  dataform_pool_name = "projects/${data.google_project.current.number}/locations/global/workloadIdentityPools/gso-github-dataform"
}

# workload identity pool for all dataform actions on our github
resource "google_iam_workload_identity_pool" "dataform" {
  count = local.owns_shared_resources ? 1 : 0

  project                   = var.project_id
  workload_identity_pool_id = "gso-github-dataform"
  display_name              = "GSO GitHub Dataform in CI"
  description               = "OIDC federation for executing Dataform pipelines from the GitHub repository."
}

# allow github actions in the data repository to authenticate with gcp
resource "google_iam_workload_identity_pool_provider" "github_dataform" {
  count = local.owns_shared_resources ? 1 : 0

  project                            = var.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.dataform[0].workload_identity_pool_id
  workload_identity_pool_provider_id = "github-oidc"
  display_name                       = "GitHub Actions Dataform"
  # id is used per-recommendation to avoid the case where others can claim our name / repo.
  # source: https://docs.cloud.google.com/iam/docs/workload-identity-federation-with-deployment-pipelines#mappings-and-conditions
  attribute_condition = "assertion.repository_id == '${var.data_github_repository_id}'"

  attribute_mapping = {
    "google.subject" = "assertion.sub"
    # use to scope to repository id and branch
    # conditional is to map ref to provided claim. I could not find docs on url-encoding the slashes, so this should be safer.
    "attribute.full" = "assertion.repository_id + ':' + (assertion.ref == 'refs/heads/main' ? 'main' : (assertion.ref == 'refs/heads/dev' ? 'dev' : 'willnotmatch'))"
  }

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

# allow pool to impersonate dataform ci runner service account
# can only run on main / dev as prod / dev service account respectively
resource "google_service_account_iam_member" "dataform_ci_runner_workload_identity_user" {
  service_account_id = module.service_accounts.names["dataform_ci_runner"]
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${local.dataform_pool_name}/attribute.full/${var.data_github_repository_id}:${local.github_ref}"

  depends_on = [google_iam_workload_identity_pool_provider.github_dataform]
}
