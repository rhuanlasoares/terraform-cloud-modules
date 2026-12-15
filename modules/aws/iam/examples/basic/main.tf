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

module "iam" {
  source = "../../"

  default_tags = {
    managed_by  = "terraform"
    environment = "dev"
  }

  policies = {
    "ecr-pull-app-dev" = {
      description = "Permite pull apenas do repositório app-dev no ECR"
      statements = {
        "ecr-auth" = {
          actions   = ["ecr:GetAuthorizationToken"]
          resources = ["*"]
        }
        "ecr-pull" = {
          actions = [
            "ecr:BatchCheckLayerAvailability",
            "ecr:GetDownloadUrlForLayer",
            "ecr:BatchGetImage",
          ]
          resources = ["arn:aws:ecr:us-east-1:123456789012:repository/app-dev"]
        }
      }
    }
  }

  role_bindings = {
    "role-app-dev" = {
      role_name = "role-app-dev"

      managed_policy_arns = [
        "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy",
      ]

      policy_names = [
        "ecr-pull-app-dev",
      ]
    }
  }
}

output "policy_arns" {
  value = module.iam.policy_arns
}

output "role_policy_attachments" {
  value = module.iam.role_policy_attachments
}
