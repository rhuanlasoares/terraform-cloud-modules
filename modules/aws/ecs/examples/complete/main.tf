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
    environment = "prod"
  }

  clusters = {
    "ecs-prod" = {
      container_insights = "enhanced"
      capacity_providers = ["FARGATE", "FARGATE_SPOT"]
      default_capacity_provider_strategy = [
        {
          capacity_provider = "FARGATE"
          weight            = 1
          base              = 1
        }
      ]
      service_connect_namespace = {
        name        = "prod.internal"
        description = "Namespace privado para comunicação entre serviços ECS"
      }
    }
  }

  services = {
    "orders-backend" = {
      cluster_key        = "ecs-prod"
      exposure           = "backend"
      desired_count      = 2
      cpu                = 512
      memory             = 1024
      execution_role_arn = "arn:aws:iam::123456789012:role/ecsExecutionRole"
      task_role_arn      = "arn:aws:iam::123456789012:role/ordersBackendTaskRole"

      network = {
        subnet_ids         = ["subnet-priv-1a", "subnet-priv-1b"]
        security_group_ids = ["sg-ecs-backend"]
        assign_public_ip   = false
      }

      containers = {
        "orders" = {
          image                    = "123456789012.dkr.ecr.us-east-1.amazonaws.com/orders-api:1.0.0"
          readonly_root_filesystem = true
          port_mappings = [
            {
              name           = "api"
              container_port = 8080
              app_protocol   = "http"
            }
          ]
          environment = {
            PORT = "8080"
          }
          secrets = {
            DB_PASSWORD = "arn:aws:secretsmanager:us-east-1:123456789012:secret:orders/db-pass"
          }
          log_retention_in_days = 90
        }
      }

      service_connect = {
        enabled = true
        services = [
          {
            port_name             = "api"
            discovery_name        = "orders"
            client_alias_port     = 8080
            client_alias_dns_name = "orders.prod.internal"
          }
        ]
      }

      autoscaling = {
        min_capacity        = 2
        max_capacity        = 10
        cpu_target_value    = 65
        memory_target_value = 75
      }
    }

    "web-frontend" = {
      cluster_key        = "ecs-prod"
      exposure           = "frontend"
      desired_count      = 2
      cpu                = 512
      memory             = 1024
      execution_role_arn = "arn:aws:iam::123456789012:role/ecsExecutionRole"
      task_role_arn      = "arn:aws:iam::123456789012:role/webFrontendTaskRole"

      network = {
        subnet_ids         = ["subnet-priv-1a", "subnet-priv-1b"]
        security_group_ids = ["sg-ecs-frontend"]
        assign_public_ip   = false
      }

      containers = {
        "web" = {
          image = "123456789012.dkr.ecr.us-east-1.amazonaws.com/web-frontend:1.0.0"
          port_mappings = [
            {
              name           = "http"
              container_port = 3000
              app_protocol   = "http"
            }
          ]
          environment = {
            BACKEND_URL = "http://orders.prod.internal:8080"
          }
          health_check = {
            command  = ["CMD-SHELL", "curl -f http://localhost:3000/health || exit 1"]
            interval = 30
            timeout  = 5
            retries  = 3
          }
        }
      }

      # Exposto de forma segura via ALB Interno (+ CloudFront VPC Origin) ou ALB Regional + WAF
      load_balancers = [
        {
          target_group_arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/web-frontend/1234567890abcdef"
          container_name   = "web"
          container_port   = 3000
        }
      ]

      service_connect = {
        enabled = true
      }

      autoscaling = {
        min_capacity     = 2
        max_capacity     = 8
        cpu_target_value = 70
      }
    }
  }
}

output "clusters" {
  value = module.ecs.clusters
}

output "services" {
  value = module.ecs.services
}
