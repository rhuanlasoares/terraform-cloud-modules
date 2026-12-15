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

module "security_group" {
  source = "../../"

  default_tags = {
    managed_by  = "terraform"
    environment = "dev"
  }

  security_groups = {
    "app-dev-sg" = {
      vpc_id      = "vpc-0123456789abcdef0"
      description = "Security Group básico para aplicação interna"

      ingress_rules = {
        "vpc-http" = {
          description = "Permite HTTP apenas de dentro da VPC"
          ip_protocol = "tcp"
          from_port   = 8080
          to_port     = 8080
          cidr_ipv4   = "10.0.0.0/16"
        }
      }

      egress_rules = {
        "https-out" = {
          description = "Saída HTTPS para ECR e Secrets Manager"
          ip_protocol = "tcp"
          from_port   = 443
          to_port     = 443
          cidr_ipv4   = "0.0.0.0/0"
        }
      }
    }
  }
}

output "ids" {
  value = module.security_group.ids
}
