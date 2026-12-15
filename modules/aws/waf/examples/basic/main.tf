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

module "waf" {
  source = "../../"

  default_tags = {
    managed_by  = "terraform"
    environment = "dev"
  }

  web_acls = {
    "waf-edge-dev" = {
      scope = "CLOUDFRONT"

      managed_rules = {
        "aws-common" = {
          priority = 10
          name     = "AWSManagedRulesCommonRuleSet"
        }
      }

      rate_limit_rules = {
        "rate-limit" = {
          priority = 20
          limit    = 1000
        }
      }
    }
  }
}

output "arns" {
  value = module.waf.arns
}
