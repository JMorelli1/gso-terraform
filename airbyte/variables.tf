# == PROVIDER & PLATFORM SETUP == #

variable "client_id" {
  type        = string
  nullable    = false
  description = "Airbyte terraform app registration client id"
}

variable "client_secret" {
  type        = string
  nullable    = false
  sensitive   = true
  description = "Airbyte terraform app registration client secret"
}

variable "is_local" {
  type        = bool
  default     = true
  nullable    = false
  description = "Whether to target the local or managed Airbyte platform"
}

variable "workspace_id" {
  type        = string
  nullable    = false
  description = "Airbyte workspace id to store configuration under"
}

# == SOURCE CONFIG == #

variable "mailchimp_api_key" {
  type        = string
  nullable    = false
  sensitive   = true
  description = "Mailchimp API key"
}

variable "meta_api_key" {
  type        = string
  nullable    = false
  sensitive   = true
  description = "Meta API key for Instagram and Facebook connectors"
}

variable "meta_account_id" {
  type        = string
  nullable    = false
  sensitive   = true
  description = "Meta account id for Facebook Marketing connector"
}

variable "ga4_service_account_key_json" {
  type        = string
  nullable    = false
  sensitive   = true
  description = "GCP service account JSON key with read access to GA4 source"
}

variable "ga4_property_id" {
  type        = string
  nullable    = false
  description = "GA4 property id of the GA4 account to read from"
}

# == DESTINATION CONFIG == #

variable "gcp_project_id" {
  type        = string
  nullable    = false
  description = "Google Cloud project id where BigQuery is located"
}

variable "gcp_raw_dataset_id" {
  type        = string
  nullable    = false
  description = "BigQuery dataset name to store raw data in"
}

variable "gcp_raw_dataset_location" {
  type        = string
  default     = "us-east1"
  nullable    = false
  description = "Location of the raw BigQuery dataset"
}

variable "bq_writer_service_account_key_json" {
  type        = string
  nullable    = false
  sensitive   = true
  description = "GCP service account JSON key with write access to BigQuery"
}

# == CONNECTOR CONFIG == #

variable "schedule_cron_string" {
  type        = string
  default     = "0 0 0 * * ?" # every day at 12:00 AM
  description = "Cron (quartz) string representing the schedule of when ingestion occurs"
}

variable "schedule_time_zone" {
  type        = string
  default     = "America/New_York"
  description = "Timezone that the ingestion schedule is in"
}

variable "is_schedule_enabled" {
  type        = bool
  default     = false
  description = "Whether connections should be scheduled or manual"
}
