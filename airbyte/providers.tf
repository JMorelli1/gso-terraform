terraform {
  required_providers {
    airbyte = {
      source  = "airbytehq/airbyte"
      version = "~> 1.0"
    }
  }
}

provider "airbyte" {
  client_id     = var.client_id
  client_secret = var.client_secret
  server_url    = var.is_local ? "http://localhost:8000/api/public/v1" : "https://api.airbyte.com/v1"
  token_url     = var.is_local ? "http://localhost:8000/api/public/v1/applications/token" : "https://api.airbyte.com/v1/applications/token"
}
