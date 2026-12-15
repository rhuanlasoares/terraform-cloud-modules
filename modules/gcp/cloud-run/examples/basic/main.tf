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

module "cloud_run" {
  source = "../../"

  default_labels = {
    managed_by  = "terraform"
    environment = "dev"
  }

  services = {
    "orders-api-dev" = {
      project_id      = "meu-projeto-gcp-dev"
      location        = "southamerica-east1"
      exposure        = "backend"
      service_account = "sa-orders-api@meu-projeto-gcp-dev.iam.gserviceaccount.com"

      containers = {
        "api" = {
          image = "southamerica-east1-docker.pkg.dev/meu-projeto-gcp-dev/apps/orders-api:latest"
          port  = 8080
        }
      }

      iam_invokers = {
        "frontend-sa" = {
          member = "serviceAccount:sa-web-frontend@meu-projeto-gcp-dev.iam.gserviceaccount.com"
        }
      }
    }
  }
}

output "services" {
  value = module.cloud_run.services
}
