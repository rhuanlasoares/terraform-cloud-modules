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
    "prod-app-api" = {
      project_id   = "meu-projeto-gcp-prod"
      account_id   = "sa-app-api"
      display_name = "API Production Service Account"
      description  = "Service Account da API em produção com Workload Identity e impersonation controlada"

      iam_members = {
        "github-actions" = {
          member = "principalSet://iam.googleapis.com/projects/123456789012/locations/global/workloadIdentityPools/github/attribute.repository/my-org/my-app"
          roles  = ["roles/iam.workloadIdentityUser"]
        }
        "platform-admins-temp" = {
          member = "group:platform-admins@example.com"
          roles  = ["roles/iam.serviceAccountTokenCreator"]
          condition = {
            title       = "acesso_temporario_impersonation"
            description = "Expira ao final do ano"
            expression  = "request.time < timestamp('2026-12-31T23:59:59Z')"
          }
        }
      }
    }

    "staging-app-api" = {
      project_id   = "meu-projeto-gcp-staging"
      account_id   = "sa-app-api"
      display_name = "API Staging Service Account"
      description  = "Mesmo account_id em projeto diferente usando chave lógica distinta"
    }
  }
}

output "service_accounts" {
  value = module.service_account.service_accounts
}
