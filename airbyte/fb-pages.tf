data "airbyte_connector_configuration" "fb_pages_config" {
  connector_name    = "source-facebook-pages"
  connector_version = "3.3.0"

  configuration = jsonencode({
    page_id      = "GeorgiaSymphony"
    access_token = var.meta_api_key
  })
}

resource "airbyte_source" "fb_pages" {
  name          = "GSO Main FB Page"
  workspace_id  = var.workspace_id
  definition_id = data.airbyte_connector_configuration.fb_pages_config.definition_id
  configuration = data.airbyte_connector_configuration.fb_pages_config.configuration
}
