mock_provider "aws" {}

# Cenário 1: Criação encadeada SG-para-SG (ALB -> Frontend -> Backend) e precedência de tags
run "cria_security_groups_encadeados" {
  command = plan

  variables {
    default_tags = {
      managed_by = "terraform"
      env        = "default"
    }
    security_groups = {
      "alb-sg" = {
        vpc_id = "vpc-123456"
        tags = {
          env  = "prod"
          tier = "edge"
        }
        ingress_rules = {
          "cf" = {
            ip_protocol    = "tcp"
            from_port      = 443
            to_port        = 443
            prefix_list_id = "pl-123456"
          }
        }
      }
      "frontend-sg" = {
        vpc_id = "vpc-123456"
        ingress_rules = {
          "from-alb" = {
            ip_protocol       = "tcp"
            from_port         = 3000
            to_port           = 3000
            referenced_sg_key = "alb-sg"
          }
        }
        egress_rules = {
          "to-backend" = {
            ip_protocol       = "tcp"
            from_port         = 8080
            to_port           = 8080
            referenced_sg_key = "backend-sg"
          }
        }
      }
      "backend-sg" = {
        vpc_id = "vpc-123456"
        ingress_rules = {
          "from-frontend" = {
            ip_protocol       = "tcp"
            from_port         = 8080
            to_port           = 8080
            referenced_sg_key = "frontend-sg"
          }
        }
        egress_rules = {
          "all" = {
            ip_protocol = "-1"
            cidr_ipv4   = "0.0.0.0/0"
          }
        }
      }
    }
  }

  assert {
    condition     = length(aws_security_group.this) == 3
    error_message = "Deveriam ser planejados 3 Security Groups."
  }

  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.this) == 3 && length(aws_vpc_security_group_egress_rule.this) == 2
    error_message = "Deveriam ser planejadas 3 regras de ingress e 2 regras de egress."
  }

  assert {
    condition     = aws_security_group.this["alb-sg"].tags["managed_by"] == "terraform" && aws_security_group.this["alb-sg"].tags["env"] == "prod" && aws_security_group.this["alb-sg"].tags["Name"] == "alb-sg"
    error_message = "Tags do Security Group deveriam seguir a precedência default_tags -> sg.tags -> Name."
  }
}

# Cenário 2: Mapa vazio não deve falhar
run "aceita_mapa_vazio" {
  command = plan

  variables {
    security_groups = {}
  }

  assert {
    condition     = length(aws_security_group.this) == 0 && length(aws_vpc_security_group_ingress_rule.this) == 0
    error_message = "Nenhum recurso deveria ser criado quando security_groups está vazio."
  }
}

# Cenário 3: Teste negativo - Regra sem nenhum alvo de origem/destino
run "falha_regra_sem_alvo" {
  command = plan

  variables {
    security_groups = {
      "invalido-sg" = {
        vpc_id = "vpc-123456"
        ingress_rules = {
          "sem-alvo" = {
            ip_protocol = "tcp"
            from_port   = 80
            to_port     = 80
          }
        }
      }
    }
  }

  expect_failures = [
    var.security_groups
  ]
}

# Cenário 4: Teste negativo - referenced_sg_key inexistente
run "falha_referenced_sg_key_inexistente" {
  command = plan

  variables {
    security_groups = {
      "app-sg" = {
        vpc_id = "vpc-123456"
        ingress_rules = {
          "broken" = {
            ip_protocol       = "tcp"
            from_port         = 8080
            to_port           = 8080
            referenced_sg_key = "nao-existe-sg"
          }
        }
      }
    }
  }

  expect_failures = [
    var.security_groups
  ]
}

# Cenário 5: Teste negativo - tcp sem portas definidas
run "falha_tcp_sem_portas" {
  command = plan

  variables {
    security_groups = {
      "app-sg" = {
        vpc_id = "vpc-123456"
        ingress_rules = {
          "no-port" = {
            ip_protocol = "tcp"
            cidr_ipv4   = "10.0.0.0/16"
          }
        }
      }
    }
  }

  expect_failures = [
    var.security_groups
  ]
}

# Cenário 6: Teste negativo - Nome iniciando com prefixo reservado 'sg-'
run "falha_nome_prefixo_sg" {
  command = plan

  variables {
    security_groups = {
      "sg-proibido" = {
        vpc_id = "vpc-123456"
      }
    }
  }

  expect_failures = [
    var.security_groups
  ]
}
