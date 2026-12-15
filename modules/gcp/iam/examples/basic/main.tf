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

module "iam" {
  source = "../../"

  iam_bindings = {
    "sa-app-dev" = {
      member             = "serviceAccount:sa-app-dev@meu-projeto-gcp-dev.iam.gserviceaccount.com"
      default_project_id = "meu-projeto-gcp-dev"

      # Permissão geral no projeto
      projects = {
        "meu-projeto-gcp-dev" = {
          roles = [
            "roles/logging.logWriter",
            "roles/monitoring.metricWriter",
          ]
        }
      }

      # Permissão granular em um repositório específico do Artifact Registry
      artifact_registry_repositories = {
        "app-docker" = {
          location   = "southamerica-east1"
          repository = "app-docker"
          roles      = ["roles/artifactregistry.reader"]
        }
      }

      # Permissão granular em um secret específico do Secret Manager
      secret_manager_secrets = {
        "db-password" = {
          secret_id = "dev-db-password"
          roles     = ["roles/secretmanager.secretAccessor"]
        }
      }
    }
  }
}

output "project_iam_members" {
  value = module.iam.project_iam_members
}

output "artifact_registry_iam_members" {
  value = module.iam.artifact_registry_iam_members
}

output "secret_manager_iam_members" {
  value = module.iam.secret_manager_iam_members
}
