data "airbyte_connector_configuration" "bigquery_config" {
  connector_name    = "destination-bigquery"
  connector_version = "3.1.0"

  configuration = {
    project_id       = var.gcp_project_id
    dataset_id       = var.gcp_raw_dataset_id
    dataset_location = var.gcp_raw_dataset_location
    loading_method = {
      method = "Standard"
    }
    credentials_json = var.bq_writer_service_account_key_json
  }
}

resource "airbyte_destination" "bigquery" {
  name          = "BigQuery"
  workspace_id  = var.workspace_id
  definition_id = data.airbyte_connector_configuration.bigquery_config.definition_id
  configuration = data.airbyte_connector_configuration.bigquery_config.configuration_json
}
