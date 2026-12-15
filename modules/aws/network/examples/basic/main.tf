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

module "network" {
  source = "../../"

  default_tags = {
    managed_by  = "terraform"
    environment = "dev"
  }

  networks = {
    "vpc-isolada" = {
      cidr_block = "10.20.0.0/16"
      create_igw = false

      tags = {
        workload = "database"
      }

      subnets = {
        "db-1a" = {
          cidr_block        = "10.20.1.0/24"
          availability_zone = "us-east-1a"
        }
        "db-1b" = {
          cidr_block        = "10.20.2.0/24"
          availability_zone = "us-east-1b"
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
