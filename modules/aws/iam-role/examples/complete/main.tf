terraform {
  required_version = "= 1.14.7"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

module "iam_role" {
  source = "../../"

  default_tags = {
    managed_by  = "terraform"
    environment = "prod"
  }

  roles = {
    "role-app-ecs-prod" = {
      description          = "Role de workload ECS com trust OIDC para GitHub Actions"
      path                 = "/workloads/"
      max_session_duration = 7200
      permissions_boundary = "arn:aws:iam::123456789012:policy/company-workload-boundary"

      trust = {
        services = ["ecs-tasks.amazonaws.com"]

        oidc = {
          "github-actions" = {
            provider_arn = "arn:aws:iam::123456789012:oidc-provider/token.actions.githubusercontent.com"
            audience     = "sts.amazonaws.com"
            subjects     = ["repo:my-org/my-app:ref:refs/heads/main"]
          }
        }
      }

      tags = {
        service = "app-api"
      }
    }

    "role-cross-account-audit" = {
      description = "Role assumível por outra conta AWS mediante ExternalId"

      trust = {
        aws_principals = {
          "security-account" = {
            arns        = ["arn:aws:iam::999999999999:root"]
            external_id = "audit-ext-id-2026"
          }
        }
      }
    }
  }
}

output "roles" {
  value = module.iam_role.roles
}
