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
    environment = "dev"
  }

  albs = {
    "alb-internal-dev" = {
      vpc_id             = "vpc-0123456789abcdef0"
      subnet_ids         = ["subnet-priv-1a", "subnet-priv-1b"]
      security_group_ids = ["sg-alb-internal"]
      internal           = true

      target_groups = {
        "web" = {
          port = 3000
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
  }
}

output "target_group_arns" {
  value = module.alb.target_group_arns
}
