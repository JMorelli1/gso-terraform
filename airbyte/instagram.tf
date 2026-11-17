data "airbyte_connector_configuration" "instagram_config" {
  connector_name    = "source-instagram"
  connector_version = "4.2.51"

  configuration = jsonencode({
    access_token = var.meta_api_key
  })
}

resource "airbyte_source" "instagram" {
  name          = "Instagram"
  workspace_id  = var.workspace_id
  definition_id = data.airbyte_connector_configuration.instagram_config.definition_id
  configuration = data.airbyte_connector_configuration.instagram_config.configuration
}
