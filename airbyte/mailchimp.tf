data "airbyte_connector_configuration" "mailchimp_config" {
  connector_name    = "source-mailchimp"
  connector_version = "2.1.46"

  configuration = jsonencode({
    credentials = {
      apikey    = var.mailchimp_api_key
      auth_type = "apikey"
    }
  })
}

resource "airbyte_source" "mailchimp" {
  name          = "Mailchimp"
  workspace_id  = var.workspace_id
  definition_id = data.airbyte_connector_configuration.mailchimp_config.definition_id
  configuration = data.airbyte_connector_configuration.mailchimp_config.configuration
}
