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
    environment = "prod"
  }

  networks = {
    "vpc-prod" = {
      cidr_block           = "10.0.0.0/16"
      enable_dns_support   = true
      enable_dns_hostnames = true
      create_igw           = true

      tags = {
        cost_center = "platform"
      }

      subnets = {
        "public-1a" = {
          cidr_block              = "10.0.1.0/24"
          availability_zone       = "us-east-1a"
          map_public_ip_on_launch = true
          tags = {
            tier = "public"
          }
        }
        "private-1a" = {
          cidr_block        = "10.0.10.0/24"
          availability_zone = "us-east-1a"
          tags = {
            tier = "private"
          }
        }
        "private-1b" = {
          cidr_block        = "10.0.11.0/24"
          availability_zone = "us-east-1b"
          tags = {
            tier = "private"
          }
        }
      }

      nat_gateways = {
        "nat-1a" = {
          subnet_name = "public-1a"
        }
      }

      route_tables = {
        "rt-public" = {
          subnet_names = ["public-1a"]
          routes = [
            {
              destination_cidr_block = "0.0.0.0/0"
              use_igw                = true
            }
          ]
        }
        "rt-private" = {
          subnet_names = ["private-1a", "private-1b"]
          routes = [
            {
              destination_cidr_block = "0.0.0.0/0"
              nat_gateway_name       = "nat-1a"
            }
          ]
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

output "nat_gateway_public_ips" {
  value = module.network.nat_gateway_public_ips
}
