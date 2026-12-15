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

# Composição recomendada: cria a Service Account e conecta seu output 'members' ao módulo IAM
module "service_account" {
  source = "../../../service-account"

  service_accounts = {
    "sa-example" = {
      project_id   = "meu-projeto-gcp-prod"
      display_name = "Example Application SA"
      description  = "Service Account da aplicação example em produção"
    }
  }
}

module "iam" {
  source = "../../"

  iam_bindings = {
    "sa-example" = {
      member             = module.service_account.members["sa-example"]
      default_project_id = "meu-projeto-gcp-prod"

      # Permissões gerais cross-project (com exemplo de IAM Condition)
      projects = {
        "meu-projeto-gcp-prod" = {
          roles = [
            "roles/logging.logWriter",
            "roles/monitoring.metricWriter",
          ]
        }
        "meu-projeto-gcp-shared" = {
          roles = ["roles/viewer"]
          condition = {
            title       = "acesso_temporario_shared"
            description = "Expira ao final do ano"
            expression  = "request.time < timestamp('2026-12-31T23:59:59Z')"
          }
        }
      }

      # Granular: Artifact Registry (herdando default_project_id e também cross-project)
      artifact_registry_repositories = {
        "app-docker" = {
          location   = "southamerica-east1"
          repository = "app-docker"
          roles      = ["roles/artifactregistry.reader"]
        }
        "shared-libs" = {
          project_id = "meu-projeto-gcp-shared"
          location   = "us-central1"
          repository = "shared-libs"
          roles      = ["roles/artifactregistry.reader"]
        }
      }

      # Granular: Secret Manager cross-project
      secret_manager_secrets = {
        "db-password" = {
          project_id = "meu-projeto-gcp-shared"
          secret_id  = "prod-db-password"
          roles      = ["roles/secretmanager.secretAccessor"]
        }
      }

      # Granular: Cloud Storage Bucket
      storage_buckets = {
        "app-assets" = {
          bucket = "meu-projeto-gcp-prod-assets"
          roles  = ["roles/storage.objectViewer"]
        }
      }

      # Granular: Pub/Sub Topic e Subscription
      pubsub_topics = {
        "orders-events" = {
          topic = "orders-events"
          roles = ["roles/pubsub.publisher"]
        }
      }

      pubsub_subscriptions = {
        "orders-worker" = {
          subscription = "orders-worker-sub"
          roles        = ["roles/pubsub.subscriber"]
        }
      }

      # Granular: Impersonation em outra Service Account
      service_accounts = {
        "deployer" = {
          service_account_id = "projects/meu-projeto-gcp-shared/serviceAccounts/sa-deployer@meu-projeto-gcp-shared.iam.gserviceaccount.com"
          roles              = ["roles/iam.serviceAccountTokenCreator"]
        }
      }
    }

    # O mesmo módulo também gerencia grupos humanos / pastas
    "group-platform-viewers" = {
      member = "group:platform-viewers@example.com"

      folders = {
        "folders/123456789012" = {
          roles = ["roles/viewer"]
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

output "storage_bucket_iam_members" {
  value = module.iam.storage_bucket_iam_members
}
