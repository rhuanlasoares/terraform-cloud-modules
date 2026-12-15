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

module "waf" {
  source = "../../"

  default_tags = {
    managed_by  = "terraform"
    environment = "prod"
  }

  ip_sets = {
    "blocked-ips-edge" = {
      scope     = "CLOUDFRONT"
      addresses = ["198.51.100.10/32"]
    }
  }

  web_acls = {
    "waf-cloudfront-prod" = {
      scope       = "CLOUDFRONT"
      description = "WAF de borda para CloudFront com Managed Rules, Rate Limit e Geo/IP"

      ip_rules = {
        "block-known-bad-ips" = {
          priority   = 5
          action     = "block"
          ip_set_key = "blocked-ips-edge"
        }
      }

      managed_rules = {
        "aws-common" = {
          priority = 10
          name     = "AWSManagedRulesCommonRuleSet"
          rule_action_overrides = {
            "SizeRestrictions_BODY" = "count"
          }
        }
        "aws-known-bad" = {
          priority = 20
          name     = "AWSManagedRulesKnownBadInputsRuleSet"
        }
        "aws-sqli" = {
          priority = 30
          name     = "AWSManagedRulesSQLiRuleSet"
        }
      }

      rate_limit_rules = {
        "api-rate-limit" = {
          priority              = 40
          limit                 = 2000
          evaluation_window_sec = 300
        }
      }
    }

    "waf-alb-regional-prod" = {
      scope       = "REGIONAL"
      description = "WAF Regional para ALB em sa-east-1"

      managed_rules = {
        "aws-common" = {
          priority = 10
          name     = "AWSManagedRulesCommonRuleSet"
        }
      }

      geo_rules = {
        "block-restricted-countries" = {
          priority      = 20
          action        = "block"
          country_codes = ["KP"]
        }
      }
    }
  }
}

output "web_acls" {
  value = module.waf.web_acls
}
