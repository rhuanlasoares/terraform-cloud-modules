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
  region = "sa-east-1"
}

module "acm" {
  source = "../../"

  default_tags = {
    managed_by  = "terraform"
    environment = "dev"
  }

  certificates = {
    "app-regional" = {
      domain_name       = "app.dev.example.com"
      validation_method = "DNS"
    }
  }
}

output "arns" {
  value = module.acm.arns
}
