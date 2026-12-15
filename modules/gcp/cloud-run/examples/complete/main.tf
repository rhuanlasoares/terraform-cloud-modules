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
    environment = "prod"
  }

  services = {
    "orders-backend" = {
      project_id      = "meu-projeto-gcp-prod"
      location        = "southamerica-east1"
      exposure        = "backend"
      service_account = "sa-orders-backend@meu-projeto-gcp-prod.iam.gserviceaccount.com"

      scaling = {
        min_instance_count = 1
        max_instance_count = 20
      }

      vpc_access = {
        network    = "projects/meu-projeto-gcp-prod/global/networks/vpc-prod"
        subnetwork = "projects/meu-projeto-gcp-prod/regions/southamerica-east1/subnetworks/subnet-app-sa"
        tags       = ["cloud-run-app"]
        egress     = "PRIVATE_RANGES_ONLY"
      }

      containers = {
        "orders" = {
          image  = "southamerica-east1-docker.pkg.dev/meu-projeto-gcp-prod/apps/orders:1.0.0"
          port   = 8080
          cpu    = "2000m"
          memory = "1Gi"
          env = {
            NODE_ENV = "production"
          }
          secret_env = {
            DB_PASSWORD = {
              secret  = "orders-db-password"
              version = "latest"
            }
          }
          startup_probe = {
            path = "/health/ready"
          }
          liveness_probe = {
            path = "/health/live"
          }
        }
      }

      iam_invokers = {
        "frontend-caller" = {
          member = "serviceAccount:sa-web-frontend@meu-projeto-gcp-prod.iam.gserviceaccount.com"
        }
      }
    }

    "web-frontend" = {
      project_id      = "meu-projeto-gcp-prod"
      location        = "southamerica-east1"
      exposure        = "frontend"
      service_account = "sa-web-frontend@meu-projeto-gcp-prod.iam.gserviceaccount.com"

      scaling = {
        min_instance_count = 2
        max_instance_count = 15
      }

      vpc_access = {
        network    = "projects/meu-projeto-gcp-prod/global/networks/vpc-prod"
        subnetwork = "projects/meu-projeto-gcp-prod/regions/southamerica-east1/subnetworks/subnet-app-sa"
        tags       = ["cloud-run-app"]
        egress     = "PRIVATE_RANGES_ONLY"
      }

      containers = {
        "web" = {
          image  = "southamerica-east1-docker.pkg.dev/meu-projeto-gcp-prod/apps/web:1.0.0"
          port   = 3000
          cpu    = "1000m"
          memory = "512Mi"
          env = {
            BACKEND_URL = "https://orders-backend-xyz.a.run.app"
          }
          startup_probe = {
            path = "/api/health"
          }
        }
      }
    }
  }
}

output "services" {
  value = module.cloud_run.services
}
