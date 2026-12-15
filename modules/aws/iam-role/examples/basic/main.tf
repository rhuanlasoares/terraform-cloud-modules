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
    environment = "dev"
  }

  roles = {
    "role-app-ec2-dev" = {
      description             = "Role básica para instâncias EC2 de desenvolvimento"
      create_instance_profile = true

      trust = {
        services = ["ec2.amazonaws.com"]
      }

      tags = {
        team = "platform"
      }
    }
  }
}

output "arns" {
  value = module.iam_role.arns
}

output "names" {
  value = module.iam_role.names
}

output "instance_profile_arns" {
  value = module.iam_role.instance_profile_arns
}
