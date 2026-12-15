terraform {
  required_version = "= 1.14.7"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.12.0"
    }
  }
}

provider "google" {
  region = "southamerica-east1"
}

module "cloud_armor" {
  source = "../../"

  security_policies = {
    "armor-frontend-prod" = {
      project_id  = "meu-projeto-gcp-prod"
      description = "Política Cloud Armor de produção com OWASP, Rate Limit, Geo block e Adaptive Protection"
      type        = "CLOUD_ARMOR"

      adaptive_protection = {
        enable          = true
        rule_visibility = "STANDARD"
      }

      ip_rules = {
        "deny-malicious-ips" = {
          priority      = 100
          action        = "deny(403)"
          src_ip_ranges = ["198.51.100.10/32"]
        }
      }

      preconfigured_waf_rules = {
        "owasp-sqli" = {
          priority          = 1000
          waf_rule_set      = "sqli-v33-stable"
          sensitivity_level = 2
        }
        "owasp-xss" = {
          priority     = 1100
          waf_rule_set = "xss-v33-stable"
        }
        "owasp-rce" = {
          priority     = 1200
          waf_rule_set = "rce-v33-stable"
        }
      }

      rate_limit_rules = {
        "edge-rate-limit" = {
          priority         = 2000
          action           = "rate_based_ban"
          count            = 200
          interval_sec     = 60
          ban_duration_sec = 300
        }
      }

      custom_rules = {
        "block-restricted-region" = {
          priority   = 3000
          action     = "deny(403)"
          expression = "origin.region_code == 'KP'"
        }
      }
    }
  }
}

output "security_policies" {
  value = module.cloud_armor.security_policies
}
