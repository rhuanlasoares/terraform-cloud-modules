terraform {
  required_version = "= 1.14.7"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.12.0"
    }
  }
}

provider "google" {
  region = "southamerica-east1"
}

module "service_account" {
  source = "../../"

  service_accounts = {
    "sa-app-dev" = {
      project_id   = "meu-projeto-gcp-dev"
      display_name = "App Dev Service Account"
      description  = "Service Account básica para workloads de desenvolvimento"
    }
  }
}

output "emails" {
  value = module.service_account.emails
}

output "members" {
  value = module.service_account.members
}
