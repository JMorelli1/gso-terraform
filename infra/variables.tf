variable "project_id" {
  description = "Existing Google Cloud project ID that will contain the data foundation."
  type        = string
  nullable    = false
}

variable "environment" {
  description = "Environment name for this deployment. Used in resource names and labels."
  type        = string
  nullable    = false
}

variable "region" {
  description = "Default GCP region for future regional resources."
  type        = string
  default     = "us-east1"
}

variable "bigquery_location" {
  description = "BigQuery dataset location. Keep data-processing resources in this location later."
  type        = string
  default     = "US"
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

variable "ingestion_bucket_location" {
  description = "Location of the ingestion bucket. Must match the existing bucket when importing."
  type        = string
  default     = "us-east1"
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

variable "uploads_bucket_location" {
  description = "Cloud Storage location for manual uploads and backups. Use US by default to match BigQuery."
  type        = string
  default     = "US"
}

variable "raw_table_expiration_days" {
  description = "Default retention for newly created raw tables. Set 0 only when raw data must not expire automatically."
  type        = number
  default     = 180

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
    environment = "foundation"
    managed_by  = "terraform"
  }
}
