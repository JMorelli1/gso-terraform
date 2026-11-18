data "airbyte_connector_configuration" "fb_marketing_config" {
  connector_name    = "source-facebook-marketing"
  connector_version = "6.1.9"

  configuration = jsonencode({
    account_ids = [
      var.meta_account_id
    ]
    credentials = {
      auth_type    = "Service"
      access_token = var.meta_api_key
    }
  })
}

resource "airbyte_source" "fb_marketing" {
  name          = "FB Marketing"
  workspace_id  = var.workspace_id
  definition_id = data.airbyte_connector_configuration.fb_marketing_config.definition_id
  configuration = data.airbyte_connector_configuration.fb_marketing_config.configuration
}
