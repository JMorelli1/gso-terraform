##########################################################################################
# Dataform                                                                               #
#                                                                                        #
# One repository is shared by both environments; each environment gets its own release   #
# and workflow configuration. The shared resources (repository, GitHub token secret,     #
# service agent) are owned by the state selected by var.shared_resources_environment;    #
# apply that environment first. See context/dataform.md for manual setup steps.          #
##########################################################################################

locals {
  dataform_repository_name = "gso-data-platform"
  dataform_service_agent   = "service-${data.google_project.current.number}@gcp-sa-dataform.iam.gserviceaccount.com"
  dataform_time_zone       = "America/New_York"

  dataform_environments = {
    dev = {
      git_commitish = "dev"
      # Dev is on demand: compile the release and start the workflow manually.
      release_cron  = null
      workflow_cron = null
    }
    prod = {
      git_commitish = "main"
      # Compile main shortly before the workflow runs so the workflow executes the latest commit.
      release_cron  = "0 1 * * *"
      workflow_cron = "30 1 * * *"
    }
  }
  dataform = local.dataform_environments[var.environment]
}

###########################
# Shared (dev state only) #
###########################

# Creates the Dataform service agent so it can be granted access before the repository exists.
resource "google_project_service_identity" "dataform" {
  count    = local.owns_shared_resources ? 1 : 0
  provider = google-beta

  project = var.project_id
  service = "dataform.googleapis.com"

  depends_on = [google_project_service.required]
}

# GitHub personal access token for the private repository. Terraform manages only the secret
# container; add the token as a secret version manually so it never enters Terraform state.
resource "google_secret_manager_secret" "dataform_github_token" {
  count = local.owns_shared_resources ? 1 : 0

  project   = var.project_id
  secret_id = "gso-dataform-github-token"
  labels    = local.common_labels

  replication {
    auto {}
  }

  depends_on = [google_project_service.required]
}

resource "google_secret_manager_secret_iam_member" "dataform_github_token_accessor" {
  count = local.owns_shared_resources ? 1 : 0

  project   = var.project_id
  secret_id = google_secret_manager_secret.dataform_github_token[0].secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${local.dataform_service_agent}"

  depends_on = [google_project_service_identity.dataform]
}

resource "google_dataform_repository" "shared" {
  count    = local.owns_shared_resources ? 1 : 0
  provider = google-beta

  project      = var.project_id
  region       = var.region
  name         = local.dataform_repository_name
  display_name = "GSO data platform"
  labels       = local.common_labels

  git_remote_settings {
    url            = var.dataform_git_repository_url
    default_branch = "main"
    # "latest" lets the token be rotated by adding a new secret version without a Terraform change.
    authentication_token_secret_version = "${google_secret_manager_secret.dataform_github_token[0].id}/versions/latest"
  }

  depends_on = [google_secret_manager_secret_iam_member.dataform_github_token_accessor]
}

###################
# Per environment #
###################

# Dataset for Dataform assertions: workflow_settings.yaml sets defaultAssertionDataset to
# "dataform_assertions" and the release's schema suffix appends the environment.
resource "google_bigquery_dataset" "dataform_assertions" {
  project                    = var.project_id
  dataset_id                 = "dataform_assertions_${var.environment}"
  friendly_name              = "GSO Dataform assertions - ${var.environment}"
  description                = "Assertion views created by Dataform workflow runs."
  location                   = var.region
  delete_contents_on_destroy = false
  labels                     = local.common_labels

  depends_on = [google_project_service.required]
}

resource "google_dataform_repository_release_config" "environment" {
  provider = google-beta

  project    = var.project_id
  region     = var.region
  repository = local.dataform_repository_name
  name       = var.environment

  git_commitish = local.dataform.git_commitish
  cron_schedule = local.dataform.release_cron
  time_zone     = local.dataform.release_cron == null ? null : local.dataform_time_zone

  code_compilation_config {
    schema_suffix = var.environment
    vars = {
      environment  = var.environment
      sourceSchema = google_bigquery_dataset.gso_dataset_raw.dataset_id
    }
  }

  depends_on = [google_dataform_repository.shared]
}

resource "google_dataform_repository_workflow_config" "environment" {
  provider = google-beta

  project        = var.project_id
  region         = var.region
  repository     = local.dataform_repository_name
  name           = "dataform-workflow-${var.environment}"
  release_config = google_dataform_repository_release_config.environment.id

  cron_schedule = local.dataform.workflow_cron
  time_zone     = local.dataform.workflow_cron == null ? null : local.dataform_time_zone

  # No included targets or tags, so every action runs
  invocation_config {
    service_account = module.service_accounts.emails["dataform_runner"]
  }

  depends_on = [
    google_service_account_iam_member.dataform_agent_token_creator,
    google_service_account_iam_member.dataform_deployer_act_as,
  ]
}
