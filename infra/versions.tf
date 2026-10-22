terraform {
  required_version = ">= 1.8.0, < 2.0.0"

  required_providers {
    google = {
      source = "hashicorp/google"
      # Direct Cloud Run IAP requires Google provider 7.21 or later.
      version = "~> 7.21.0"
    }
  }
}
