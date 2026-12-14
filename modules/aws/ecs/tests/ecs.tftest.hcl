mock_provider "aws" {}

# Cenário 1: Serviço Backend 100% interno com Service Connect e Autoscaling
run "cria_ecs_backend_interno" {
  command = plan

  variables {
    default_tags = {
      managed_by = "terraform"
      env        = "default"
    }
    clusters = {
      "ecs-main" = {
        service_connect_namespace = {
          name = "app.internal"
        }
      }
    }
    services = {
      "api-backend" = {
        cluster_key        = "ecs-main"
        exposure           = "backend"
        execution_role_arn = "arn:aws:iam::123456789012:role/exec"
        network = {
          subnet_ids         = ["subnet-priv-1a"]
          security_group_ids = ["sg-backend"]
          assign_public_ip   = false
        }
        containers = {
          "api" = {
            image = "123456789012.dkr.ecr.us-east-1.amazonaws.com/api:1.0"
            port_mappings = [
              {
                name           = "http"
                container_port = 8080
              }
            ]
          }
        }
        service_connect = {
          enabled = true
          services = [
            {
              port_name             = "http"
              discovery_name        = "api"
              client_alias_port     = 8080
              client_alias_dns_name = "api.app.internal"
            }
          ]
        }
        autoscaling = {
          min_capacity        = 2
          max_capacity        = 6
          cpu_target_value    = 70
          memory_target_value = 80
        }
      }
    }
  }

  assert {
    condition     = length(aws_ecs_cluster.this) == 1 && length(aws_ecs_service.this) == 1
    error_message = "Deveria planejar 1 cluster e 1 serviço ECS backend."
  }

  assert {
    condition     = aws_ecs_service.this["api-backend"].network_configuration[0].assign_public_ip == false
    error_message = "O serviço backend deve manter assign_public_ip = false."
  }

  assert {
    condition     = length(aws_appautoscaling_target.this) == 1 && length(aws_appautoscaling_policy.cpu) == 1 && length(aws_appautoscaling_policy.memory) == 1
    error_message = "Deveriam ser planejados os recursos de autoscaling (target, CPU e memória)."
  }
}

# Cenário 2: Serviço Frontend interno exposto via ALB Target Group
run "cria_ecs_frontend_via_alb" {
  command = plan

  variables {
    services = {
      "web-frontend" = {
        cluster_arn        = "arn:aws:ecs:us-east-1:123456789012:cluster/ecs-ext"
        exposure           = "frontend"
        execution_role_arn = "arn:aws:iam::123456789012:role/exec"
        network = {
          subnet_ids         = ["subnet-priv-1a", "subnet-priv-1b"]
          security_group_ids = ["sg-frontend"]
          assign_public_ip   = false
        }
        containers = {
          "web" = {
            image = "123456789012.dkr.ecr.us-east-1.amazonaws.com/web:1.0"
            port_mappings = [
              {
                name           = "web"
                container_port = 3000
              }
            ]
          }
        }
        load_balancers = [
          {
            target_group_arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/web/123"
            container_name   = "web"
            container_port   = 3000
          }
        ]
      }
    }
  }

  assert {
    condition     = aws_ecs_service.this["web-frontend"].network_configuration[0].assign_public_ip == false
    error_message = "Mesmo em exposure = frontend, o container deve manter assign_public_ip = false."
  }

  assert {
    condition     = length(aws_ecs_service.this["web-frontend"].load_balancer) == 1
    error_message = "O serviço frontend deve estar vinculado ao load balancer."
  }
}

# Cenário 3: Mapas vazios não devem falhar
run "aceita_mapas_vazios" {
  command = plan

  variables {
    clusters = {}
    services = {}
  }

  assert {
    condition     = length(aws_ecs_cluster.this) == 0 && length(aws_ecs_service.this) == 0
    error_message = "Nenhum recurso deveria ser criado quando clusters e services estão vazios."
  }
}

# Cenário 4: Teste negativo - assign_public_ip = true bloqueado
run "falha_assign_public_ip_true" {
  command = plan

  variables {
    services = {
      "inseguro" = {
        cluster_arn        = "arn:aws:ecs:us-east-1:123456789012:cluster/ecs-ext"
        exposure           = "frontend"
        execution_role_arn = "arn:aws:iam::123456789012:role/exec"
        network = {
          subnet_ids         = ["subnet-pub-1a"]
          security_group_ids = ["sg-1"]
          assign_public_ip   = true
        }
        containers = {
          "web" = {
            image         = "nginx:latest"
            port_mappings = [{ name = "http", container_port = 80 }]
          }
        }
        load_balancers = [
          {
            target_group_arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/web/123"
            container_name   = "web"
            container_port   = 80
          }
        ]
      }
    }
  }

  expect_failures = [
    var.services
  ]
}

# Cenário 5: Teste negativo - frontend sem load_balancers bloqueado
run "falha_frontend_sem_alb" {
  command = plan

  variables {
    services = {
      "frontend-sem-lb" = {
        cluster_arn        = "arn:aws:ecs:us-east-1:123456789012:cluster/ecs-ext"
        exposure           = "frontend"
        execution_role_arn = "arn:aws:iam::123456789012:role/exec"
        network = {
          subnet_ids         = ["subnet-priv-1a"]
          security_group_ids = ["sg-1"]
        }
        containers = {
          "web" = {
            image         = "nginx:latest"
            port_mappings = [{ name = "http", container_port = 80 }]
          }
        }
      }
    }
  }

  expect_failures = [
    var.services
  ]
}
