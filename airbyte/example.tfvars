####################
# EXAMPLE SETTINGS #
####################

is_local      = true
client_id     = "xxx"
client_secret = "xxx"
workspace_id  = "xxx" # get from url (https://<airbyte-host>/workspaces/<workspace-id>)

is_schedule_enabled  = true
schedule_cron_string = "0 0 0 * * ?" # quartz syntax
schedule_time_zone   = "America/New_York"

mailchimp_api_key            = "xxx"
meta_api_key                 = "xxx"
meta_account_id              = "some-numerical-id"
ga4_property_id              = "some-numerical-id"
ga4_service_account_key_json = <<-EOT
{
  "type": "service_account",
  "project_id": "some-project",
  "private_key_id": "xxx",
  "private_key": "-----BEGIN PRIVATE KEY-----\nempty\n-----END PRIVATE KEY-----\n",
  "client_email": "your-sa-email-with-ga4-read-permissions",
  "client_id": "some-numerical-id",
  "auth_uri": "https://accounts.google.com/o/oauth2/auth",
  "token_uri": "https://oauth2.googleapis.com/token",
  "auth_provider_x509_cert_url": "https://www.googleapis.com/oauth2/v1/certs",
  "client_x509_cert_url": "https://...",
  "universe_domain": "googleapis.com"
}
EOT

gcp_project_id                     = "your-bigquery-project-id"
gcp_raw_dataset_id                 = "your-raw-dataset"
gcp_raw_dataset_location           = "us-east1"
bq_writer_service_account_key_json = <<-EOT
{
  "type": "service_account",
  "project_id": "some-project",
  "private_key_id": "xxx",
  "private_key": "-----BEGIN PRIVATE KEY-----\nempty\n-----END PRIVATE KEY-----\n",
  "client_email": "your-sa-email-with-bigquery-write-permissions",
  "client_id": "some-numerical-id",
  "auth_uri": "https://accounts.google.com/o/oauth2/auth",
  "token_uri": "https://oauth2.googleapis.com/token",
  "auth_provider_x509_cert_url": "https://www.googleapis.com/oauth2/v1/certs",
  "client_x509_cert_url": "https://...",
  "universe_domain": "googleapis.com"
}
EOT
