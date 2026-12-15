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

module "cloudfront" {
  source = "../../"

  default_tags = {
    managed_by  = "terraform"
    environment = "dev"
  }

  vpc_origins = {
    "alb-internal-dev" = {
      arn                    = "arn:aws:elasticloadbalancing:sa-east-1:123456789012:loadbalancer/app/alb-internal-dev/1234567890abcdef"
      origin_protocol_policy = "http-only"
    }
  }

  distributions = {
    "web-dev" = {
      web_acl_id = "arn:aws:wafv2:us-east-1:123456789012:global/webacl/waf-edge-dev/1234"

      origins = {
        "alb-vpc-origin" = {
          domain_name    = "internal-alb-dev.sa-east-1.elb.amazonaws.com"
          vpc_origin_key = "alb-internal-dev"
        }
      }

      default_cache_behavior = {
        target_origin_id = "alb-vpc-origin"
      }
    }
  }
}

output "distributions" {
  value = module.cloudfront.distributions
}
