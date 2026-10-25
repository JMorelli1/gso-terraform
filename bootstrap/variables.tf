variable "project_id" {
  description = "Existing Google Cloud project ID that will contain the class project."
  type        = string
  nullable    = false
}

variable "region" {
  description = "Default regional location for the state bucket. Choose a location close to the team."
  type        = string
  default     = "us-east1"
}

variable "state_bucket_name" {
  description = "Globally unique GCS bucket name for Terraform state, for example my-team-gso-tf-state."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9._-]{1,220}[a-z0-9]$", var.state_bucket_name))
    error_message = "state_bucket_name must be a valid, globally unique lowercase GCS bucket name."
  }
}

variable "github_repository" {
  description = "GitHub repository allowed to exchange OIDC tokens, in OWNER/REPOSITORY form."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[^/]+/[^/]+$", var.github_repository))
    error_message = "github_repository must use OWNER/REPOSITORY format."
  }
}

variable "labels" {
  description = "Extra labels applied to the Terraform state bucket."
  type        = map(string)
  default = {
    application = "gso"
    environment = "foundation"
    managed_by  = "terraform"
  }
}

variable "terraform_deployer_roles" {
  description = "Non-primitive project roles required only by the GitHub Actions apply identity to manage this small foundation."
  type        = set(string)
  default     = []
}

variable "terraform_plan_roles" {
  description = "Non-primitive project roles required only by the GitHub Actions plan identity to read infrastructure metadata and IAM policies for refreshed Terraform plans."
  type        = set(string)
  default     = []
}
