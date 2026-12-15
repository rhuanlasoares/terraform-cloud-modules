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

module "network" {
  source = "../../"

  default_labels = {
    managed_by  = "terraform"
    environment = "prod"
  }

  networks = {
    "vpc-prod" = {
      project_id   = "meu-projeto-gcp-prod"
      description  = "VPC de produção completa com PSA, Cloud Router e Cloud NAT"
      routing_mode = "GLOBAL"

      labels = {
        cost_center = "core-infra"
      }

      subnets = {
        "subnet-app-sa" = {
          region                   = "southamerica-east1"
          ip_cidr_range            = "10.0.1.0/24"
          private_ip_google_access = true
        }
        "subnet-data-sa" = {
          region                   = "southamerica-east1"
          ip_cidr_range            = "10.0.2.0/24"
          private_ip_google_access = true
        }
        "subnet-proxy-sa" = {
          region        = "southamerica-east1"
          ip_cidr_range = "10.129.0.0/23"
          purpose       = "REGIONAL_MANAGED_PROXY"
          role          = "ACTIVE"
        }
      }

      psa = {
        address       = "10.0.16.0"
        prefix_length = 20
        labels = {
          purpose = "cloud-sql"
        }
      }

      routers = {
        "router-sa" = {
          region = "southamerica-east1"
          asn    = 64514
        }
      }

      nats = {
        "nat-sa" = {
          router_name                        = "router-sa"
          region                             = "southamerica-east1"
          source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
        }
      }
    }
  }
}

output "vpc_ids" {
  value = module.network.vpc_ids
}

output "subnet_ids" {
  value = module.network.subnet_ids
}
