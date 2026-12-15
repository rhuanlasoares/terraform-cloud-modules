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

# Composição recomendada: cria a IAM Role e conecta seu output 'names' ao módulo IAM
module "iam_role" {
  source = "../../../iam-role"

  default_tags = {
    managed_by  = "terraform"
    environment = "prod"
  }

  roles = {
    "role-app-example" = {
      description = "Role do serviço example no ECS com deploy via GitHub Actions"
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
    }
  }
}

module "iam" {
  source = "../../"

  default_tags = {
    managed_by  = "terraform"
    environment = "prod"
  }

  policies = {
    "ecr-pull-app-docker" = {
      description = "Permite pull apenas do repositório app-docker no ECR"
      path        = "/workloads/"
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
          resources = ["arn:aws:ecr:us-east-1:123456789012:repository/app-docker"]
        }
      }
      tags = {
        scope = "ecr"
      }
    }
  }

  role_bindings = {
    "role-app-example" = {
      role_name = module.iam_role.names["role-app-example"]

      managed_policy_arns = [
        "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy",
      ]

      policy_names = [
        "ecr-pull-app-docker",
      ]

      inline_policies = {
        "secret-db-password" = {
          statements = {
            "read-secret" = {
              actions   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
              resources = ["arn:aws:secretsmanager:us-east-1:999999999999:secret:prod/db-password-*"]
            }
          }
        }
        "s3-assets-read" = {
          statements = {
            "list-bucket" = {
              actions   = ["s3:ListBucket"]
              resources = ["arn:aws:s3:::example-app-assets"]
              conditions = {
                "only-prefix" = {
                  test     = "StringLike"
                  variable = "s3:prefix"
                  values   = ["public/*"]
                }
              }
            }
            "get-objects" = {
              actions   = ["s3:GetObject"]
              resources = ["arn:aws:s3:::example-app-assets/public/*"]
            }
          }
        }
      }
    }
  }

  group_bindings = {
    "platform-readonly" = {
      group_name = "platform-readonly"
      managed_policy_arns = [
        "arn:aws:iam::aws:policy/ReadOnlyAccess",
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

output "group_policy_attachments" {
  value = module.iam.group_policy_attachments
}
