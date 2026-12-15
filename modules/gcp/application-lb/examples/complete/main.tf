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
    environment = "prod"
  }

  serverless_negs = {
    "web-frontend-neg" = {
      project_id             = "meu-projeto-gcp-prod"
      region                 = "southamerica-east1"
      cloud_run_service_name = "web-frontend"
    }
    "orders-backend-neg" = {
      project_id             = "meu-projeto-gcp-prod"
      region                 = "southamerica-east1"
      cloud_run_service_name = "orders-backend"
    }
  }

  external_lbs = {
    "lb-frontend-prod" = {
      project_id           = "meu-projeto-gcp-prod"
      managed_ssl_domains  = ["app.example.com"]
      enable_http_redirect = true
      default_backend_key  = "web"

      backends = {
        "web" = {
          serverless_neg_key = "web-frontend-neg"
          security_policy    = "projects/meu-projeto-gcp-prod/global/securityPolicies/armor-frontend-prod"
          enable_cdn         = false
          custom_response_headers = [
            "Strict-Transport-Security: max-age=31536000; includeSubDomains; preload",
            "X-Frame-Options: DENY",
            "X-Content-Type-Options: nosniff"
          ]
        }
      }
    }
  }

  internal_lbs = {
    "ilb-api-prod" = {
      project_id          = "meu-projeto-gcp-prod"
      region              = "southamerica-east1"
      network             = "projects/meu-projeto-gcp-prod/global/networks/vpc-prod"
      subnetwork          = "projects/meu-projeto-gcp-prod/regions/southamerica-east1/subnetworks/subnet-app-sa"
      port                = 80
      default_backend_key = "orders"

      backends = {
        "orders" = {
          serverless_neg_key = "orders-backend-neg"
        }
      }
    }
  }
}

output "external_lbs" {
  value = module.application_lb.external_lbs
}

output "internal_lbs" {
  value = module.application_lb.internal_lbs
}
