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

module "ecs" {
  source = "../../"

  default_tags = {
    managed_by  = "terraform"
    environment = "dev"
  }

  clusters = {
    "ecs-dev" = {}
  }

  services = {
    "api-internal" = {
      cluster_key        = "ecs-dev"
      exposure           = "backend"
      desired_count      = 1
      cpu                = 256
      memory             = 512
      execution_role_arn = "arn:aws:iam::123456789012:role/ecsTaskExecutionRole"

      network = {
        subnet_ids         = ["subnet-priv-1a", "subnet-priv-1b"]
        security_group_ids = ["sg-backend-internal"]
        assign_public_ip   = false
      }

      containers = {
        "api" = {
          image = "123456789012.dkr.ecr.us-east-1.amazonaws.com/api:latest"
          port_mappings = [
            {
              name           = "http"
              container_port = 8080
            }
          ]
        }
      }
    }
  }
}

output "services" {
  value = module.ecs.services
}
