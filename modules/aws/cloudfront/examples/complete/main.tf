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
    environment = "prod"
  }

  vpc_origins = {
    "alb-frontend-vpc-origin" = {
      arn                    = "arn:aws:elasticloadbalancing:sa-east-1:123456789012:loadbalancer/app/alb-frontend-vpc-origin/abcdef123456"
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "http-only"
    }
  }

  origin_access_controls = {
    "oac-static-assets" = {
      description                       = "OAC para bucket S3 de assets estáticos"
      origin_access_control_origin_type = "s3"
    }
  }

  response_headers_policies = {
    "strict-security-headers" = {
      frame_option            = "DENY"
      content_security_policy = "default-src 'self'; img-src 'self' data: https:;"
    }
  }

  distributions = {
    "app-prod" = {
      comment             = "Frontend seguro via CloudFront VPC Origin + WAFv2 + Security Headers"
      aliases             = ["app.example.com"]
      acm_certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/12345678-1234-1234-1234-123456789012"
      web_acl_id          = "arn:aws:wafv2:us-east-1:123456789012:global/webacl/waf-cloudfront-prod/1234"

      origins = {
        "alb-origin" = {
          domain_name    = "internal-alb-frontend-vpc-origin.sa-east-1.elb.amazonaws.com"
          vpc_origin_key = "alb-frontend-vpc-origin"
        }
        "s3-assets" = {
          domain_name               = "app-static-assets-prod.s3.sa-east-1.amazonaws.com"
          origin_access_control_key = "oac-static-assets"
        }
      }

      default_cache_behavior = {
        target_origin_id            = "alb-origin"
        response_headers_policy_key = "strict-security-headers"
      }

      ordered_cache_behaviors = [
        {
          path_pattern                = "/assets/*"
          target_origin_id            = "s3-assets"
          response_headers_policy_key = "strict-security-headers"
        }
      ]
    }
  }
}

output "distributions" {
  value = module.cloudfront.distributions
}
