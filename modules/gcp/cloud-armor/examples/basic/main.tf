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
    "armor-edge-dev" = {
      project_id = "meu-projeto-gcp-dev"

      preconfigured_waf_rules = {
        "block-sqli" = {
          priority     = 1000
          waf_rule_set = "sqli-v33-stable"
        }
        "block-xss" = {
          priority     = 1100
          waf_rule_set = "xss-v33-stable"
        }
      }
    }
  }
}

output "ids" {
  value = module.cloud_armor.ids
}
