variable "iap_oauth_client_id" {
  description = "Existing Google Auth Platform Web application OAuth client ID for Cloud Run IAP."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[^[:space:]]+\\.apps\\.googleusercontent\\.com$", var.iap_oauth_client_id))
    error_message = "Set iap_oauth_client_id to a Google OAuth client ID ending in .apps.googleusercontent.com."
  }
}

variable "iap_oauth_client_secret" {
  description = "OAuth client secret for IAP. Supply through TF_VAR_iap_oauth_client_secret; stored in Terraform state."
  type        = string
  sensitive   = true
  nullable    = false

  validation {
    condition     = length(trimspace(var.iap_oauth_client_secret)) > 0
    error_message = "Set a nonempty iap_oauth_client_secret."
  }
}

variable "project_id" {
  description = "Existing Google Cloud project ID that will contain the data foundation."
  type        = string
  nullable    = false
}

variable "environment" {
  description = "Environment name for this deployment. Used in resource names and labels."
  type        = string
  nullable    = false

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "Dataform CI / CD does not support permissions on GitHub refs with this environment!"
  }
}

variable "region" {
  description = "Shared GCP region for buckets, BigQuery datasets, and other regional resources."
  type        = string
  default     = "us-east1"
}

variable "ingestion_bucket_name" {
  description = "Base name for the ingestion bucket. Terraform appends -<environment>."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9._-]{1,220}[a-z0-9]$", var.ingestion_bucket_name))
    error_message = "ingestion_bucket_name must be a valid, globally unique lowercase GCS bucket name."
  }
}

variable "uploads_bucket_name" {
  description = "Base name for the manual uploads and backups bucket. Terraform appends -<environment>."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9._-]{1,220}[a-z0-9]$", var.uploads_bucket_name))
    error_message = "uploads_bucket_name must be a valid, globally unique lowercase GCS bucket name."
  }
}

variable "raw_table_expiration_days" {
  description = "Default retention for newly created raw tables. Set 0 only when raw data must not expire automatically."
  type        = number
  default     = 60

  validation {
    condition     = var.raw_table_expiration_days >= 0
    error_message = "raw_table_expiration_days must be zero or a positive number."
  }
}

variable "labels" {
  description = "Extra labels applied to supported resources."
  type        = map(string)
  default = {
    application = "gso"
    managed_by  = "terraform"
  }
}

variable "data_github_repository_id" {
  description = "ID of the GitHub repository allowed to exchange OIDC tokens. Must be where the repo where data pipelines are stored."
  type        = string
  nullable    = false
}

variable "dataform_git_repository_url" {
  description = "HTTPS URL of the Git repository the shared Dataform repository connects to. Only used by the state that owns shared resources (see shared_resources_environment)."
  type        = string
  default     = "https://github.com/Radioactive-Link/gso-data-platform.git"
  nullable    = false

  validation {
    condition     = can(regex("^https://[^[:space:]]+\\.git$", var.dataform_git_repository_url))
    error_message = "dataform_git_repository_url must be an HTTPS Git URL ending in .git; the GitHub token connection does not support SSH URLs."
  }
}

variable "shared_resources_environment" {
  description = "Environment whose state owns resources that exist once per project (Dataform repository, GitHub token secret, Dataform WIF pool). Use dev when both environments are deployed; use prod for a prod-only deployment."
  type        = string
  default     = "dev"
  nullable    = false

  validation {
    condition     = contains(["dev", "prod"], var.shared_resources_environment)
    error_message = "shared_resources_environment must be dev or prod."
  }
}

variable "worker_schedule_enabled" {
  description = "Create the daily 01:00 EST Cloud Scheduler trigger for this environment's worker."
  type        = bool
  default     = false
  nullable    = false
}

variable "worker_airbyte_connection_ids" {
  description = "Comma-separated Airbyte connection IDs the worker reports on and syncs by default (AIRBYTE_CONNECTION_IDS). Leave empty to omit the variable from the job."
  type        = string
  default     = ""
  nullable    = false
}

variable "worker_airbyte_client_id" {
  description = "Airbyte Application client ID for the worker. Supply through TF_VAR_worker_airbyte_client_id; stored in Secret Manager and Terraform state."
  type        = string
  sensitive   = true
  nullable    = false

  validation {
    condition     = length(trimspace(var.worker_airbyte_client_id)) > 0
    error_message = "Set a nonempty worker_airbyte_client_id."
  }
}

variable "worker_airbyte_client_secret" {
  description = "Airbyte Application client secret for the worker. Supply through TF_VAR_worker_airbyte_client_secret; stored in Secret Manager and Terraform state."
  type        = string
  sensitive   = true
  nullable    = false

  validation {
    condition     = length(trimspace(var.worker_airbyte_client_secret)) > 0
    error_message = "Set a nonempty worker_airbyte_client_secret."
  }
}
