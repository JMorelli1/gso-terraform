data "airbyte_connector_configuration" "ga4_config" {
  connector_name    = "source-google-analytics-data-api"
  connector_version = "2.11.10"

  configuration = jsonencode({
    property_ids = [
      var.ga4_property_id
    ]
    credentials = {
      auth_type        = "Service"
      credentials_json = var.ga4_service_account_key_json
    }
  })
}

resource "airbyte_source" "ga4" {
  name          = "Google Analytics (GA4)"
  workspace_id  = var.workspace_id
  definition_id = data.airbyte_connector_configuration.ga4_config.definition_id
  configuration = data.airbyte_connector_configuration.ga4_config.configuration
}
