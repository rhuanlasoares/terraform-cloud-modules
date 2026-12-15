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

module "alb" {
  source = "../../"

  default_tags = {
    managed_by  = "terraform"
    environment = "prod"
  }

  albs = {
    # Padrão Ouro: ALB Interno consumido pelo CloudFront VPC Origin
    "alb-frontend-vpc-origin" = {
      vpc_id             = "vpc-0123456789abcdef0"
      subnet_ids         = ["subnet-priv-1a", "subnet-priv-1b"]
      security_group_ids = ["sg-alb-vpc-origin"]
      internal           = true

      target_groups = {
        "web" = {
          port = 3000
          health_check = {
            path = "/api/health"
          }
        }
      }

      listeners = {
        "http" = {
          port     = 80
          protocol = "HTTP"
          default_action = {
            type             = "forward"
            target_group_key = "web"
          }
        }
      }
    }

    # Alternativa Regional: ALB Internet-Facing com HTTPS + WAFv2 Regional + redirect HTTP->HTTPS
    "alb-regional-edge" = {
      vpc_id             = "vpc-0123456789abcdef0"
      subnet_ids         = ["subnet-pub-1a", "subnet-pub-1b"]
      security_group_ids = ["sg-alb-regional"]
      internal           = false
      waf_acl_arn        = "arn:aws:wafv2:sa-east-1:123456789012:regional/webacl/waf-alb-regional-prod/1234"

      target_groups = {
        "web" = {
          port = 3000
        }
      }

      listeners = {
        "http-redirect" = {
          port     = 80
          protocol = "HTTP"
          default_action = {
            type     = "redirect"
            redirect = {}
          }
        }
        "https" = {
          port            = 443
          protocol        = "HTTPS"
          certificate_arn = "arn:aws:acm:sa-east-1:123456789012:certificate/12345678-1234-1234-1234-123456789012"
          default_action = {
            type = "fixed-response"
            fixed_response = {
              status_code  = "404"
              message_body = "Not Found"
            }
          }
        }
      }

      listener_rules = {
        "web-host" = {
          listener_key     = "https"
          priority         = 10
          target_group_key = "web"
          host_headers     = ["app.example.com"]
        }
      }
    }
  }
}

output "albs" {
  value = module.alb.albs
}

output "target_group_arns" {
  value = module.alb.target_group_arns
}
