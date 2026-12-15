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
    environment = "prod"
  }

  security_groups = {
    "alb-internal-sg" = {
      vpc_id      = "vpc-0123456789abcdef0"
      description = "ALB interno acessível apenas pelo CloudFront VPC Origin"

      ingress_rules = {
        "cloudfront-origin" = {
          description    = "Tráfego HTTPS oriundo do prefix list gerenciado do CloudFront"
          ip_protocol    = "tcp"
          from_port      = 443
          to_port        = 443
          prefix_list_id = "pl-3b927c52"
        }
      }

      egress_rules = {
        "to-frontend-ecs" = {
          description       = "Encaminha para tasks ECS frontend"
          ip_protocol       = "tcp"
          from_port         = 3000
          to_port           = 3000
          referenced_sg_key = "ecs-frontend-sg"
        }
      }
    }

    "ecs-frontend-sg" = {
      vpc_id      = "vpc-0123456789abcdef0"
      description = "Tasks ECS Frontend (sem exposição pública)"

      ingress_rules = {
        "from-alb" = {
          description       = "Recebe tráfego exclusivamente do ALB"
          ip_protocol       = "tcp"
          from_port         = 3000
          to_port           = 3000
          referenced_sg_key = "alb-internal-sg"
        }
      }

      egress_rules = {
        "to-backend-ecs" = {
          description       = "Chama API backend interna"
          ip_protocol       = "tcp"
          from_port         = 8080
          to_port           = 8080
          referenced_sg_key = "ecs-backend-sg"
        }
        "https-aws-apis" = {
          description = "Acesso HTTPS a ECR/Logs/Secrets"
          ip_protocol = "tcp"
          from_port   = 443
          to_port     = 443
          cidr_ipv4   = "0.0.0.0/0"
        }
      }
    }

    "ecs-backend-sg" = {
      vpc_id      = "vpc-0123456789abcdef0"
      description = "Tasks ECS Backend 100% internas"

      ingress_rules = {
        "from-frontend" = {
          description       = "Recebe chamadas apenas do ECS Frontend"
          ip_protocol       = "tcp"
          from_port         = 8080
          to_port           = 8080
          referenced_sg_key = "ecs-frontend-sg"
        }
      }

      egress_rules = {
        "all-outbound" = {
          description = "Egress completo para dependências via NAT/VPC Endpoints"
          ip_protocol = "-1"
          cidr_ipv4   = "0.0.0.0/0"
        }
      }
    }
  }
}

output "security_groups" {
  value = module.security_group.security_groups
}
