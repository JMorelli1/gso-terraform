terraform {
  required_version = ">= 1.8.0, < 2.0.0"

  required_providers {
    google = {
      source = "hashicorp/google"
      # Direct Cloud Run IAP requires Google provider 7.21 or later.
      version = "~> 7.21.0"
    }
    google-beta = {
      source = "hashicorp/google-beta"
      # Dataform repositories, release configs, and workflow configs are only available in the beta provider.
      version = "~> 7.21.0"
    }
  }
}
