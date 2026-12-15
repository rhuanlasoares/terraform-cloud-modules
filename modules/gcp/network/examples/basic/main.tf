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
    environment = "dev"
  }

  networks = {
    "vpc-dev" = {
      project_id  = "meu-projeto-gcp-dev"
      description = "VPC de desenvolvimento com subnet e PSA"

      labels = {
        team = "platform"
      }

      subnets = {
        "subnet-app" = {
          region        = "southamerica-east1"
          ip_cidr_range = "10.10.1.0/24"
        }
      }

      psa = {
        address       = "10.10.16.0"
        prefix_length = 20
        labels = {
          purpose = "private-services"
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
