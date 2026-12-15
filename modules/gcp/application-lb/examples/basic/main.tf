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

module "application_lb" {
  source = "../../"

  default_labels = {
    managed_by  = "terraform"
    environment = "dev"
  }

  serverless_negs = {
    "web-dev-neg" = {
      project_id             = "meu-projeto-gcp-dev"
      region                 = "southamerica-east1"
      cloud_run_service_name = "web-frontend-dev"
    }
  }

  external_lbs = {
    "lb-web-dev" = {
      project_id          = "meu-projeto-gcp-dev"
      managed_ssl_domains = ["dev.example.com"]
      default_backend_key = "web"

      backends = {
        "web" = {
          serverless_neg_key = "web-dev-neg"
          security_policy    = "projects/meu-projeto-gcp-dev/global/securityPolicies/armor-edge-dev"
        }
      }
    }
  }
}

output "external_ip_addresses" {
  value = module.application_lb.external_ip_addresses
}
