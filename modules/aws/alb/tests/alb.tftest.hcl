mock_provider "aws" {}

# Cenário 1: ALB Interno para VPC Origin e ALB Regional HTTPS com WAF e Redirect HTTP->HTTPS
run "cria_albs_interno_e_regional" {
  command = plan

  variables {
    default_tags = {
      managed_by = "terraform"
      env        = "default"
    }
    albs = {
      "alb-int" = {
        vpc_id             = "vpc-123"
        subnet_ids         = ["sub-priv-1a", "sub-priv-1b"]
        security_group_ids = ["sg-int"]
        internal           = true
        tags = {
          env = "prod"
        }
        target_groups = {
          "tg-web" = { port = 3000 }
        }
        listeners = {
          "http" = {
            port     = 80
            protocol = "HTTP"
            default_action = {
              type             = "forward"
              target_group_key = "tg-web"
            }
          }
        }
      }

      "alb-ext" = {
        vpc_id             = "vpc-123"
        subnet_ids         = ["sub-pub-1a", "sub-pub-1b"]
        security_group_ids = ["sg-ext"]
        internal           = false
        waf_acl_arn        = "arn:aws:wafv2:us-east-1:123456789012:regional/webacl/waf/abc"
        target_groups = {
          "tg-app" = { port = 8080 }
        }
        listeners = {
          "http" = {
            port     = 80
            protocol = "HTTP"
            default_action = {
              type     = "redirect"
              redirect = {}
            }
          }
          "https" = {
            port            = 443
            protocol        = "HTTPS"
            certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/cert-1"
            default_action = {
              type             = "forward"
              target_group_key = "tg-app"
            }
          }
        }
        listener_rules = {
          "api-path" = {
            listener_key     = "https"
            priority         = 100
            target_group_key = "tg-app"
            path_patterns    = ["/api/*"]
          }
        }
      }
    }
  }

  assert {
    condition     = length(aws_lb.this) == 2 && length(aws_lb_target_group.this) == 2 && length(aws_lb_listener.this) == 3 && length(aws_lb_listener_rule.this) == 1 && length(aws_wafv2_web_acl_association.this) == 1
    error_message = "Todos os recursos dos ALBs interno e regional deveriam ser planejados."
  }

  assert {
    condition     = aws_lb.this["alb-int"].internal == true && aws_lb.this["alb-int"].drop_invalid_header_fields == true && aws_lb.this["alb-int"].tags["env"] == "prod"
    error_message = "ALB interno deveria preservar internal = true, drop_invalid_header_fields = true e precedência de tags."
  }
}

# Cenário 2: Mapa vazio não deve falhar
run "aceita_mapa_vazio" {
  command = plan

  variables {
    albs = {}
  }

  assert {
    condition     = length(aws_lb.this) == 0 && length(aws_lb_target_group.this) == 0
    error_message = "Nenhum recurso deveria ser criado quando albs está vazio."
  }
}

# Cenário 3: Teste negativo - ALB público (internal = false) com HTTP forward sem redirect
run "falha_alb_publico_http_sem_redirect" {
  command = plan

  variables {
    albs = {
      "alb-inseguro" = {
        vpc_id             = "vpc-123"
        subnet_ids         = ["sub-1", "sub-2"]
        security_group_ids = ["sg-1"]
        internal           = false
        target_groups = {
          "web" = { port = 80 }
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

  expect_failures = [
    var.albs
  ]
}

# Cenário 4: Teste negativo - Listener HTTPS sem certificate_arn
run "falha_https_sem_certificado" {
  command = plan

  variables {
    albs = {
      "alb-sem-cert" = {
        vpc_id             = "vpc-123"
        subnet_ids         = ["sub-1", "sub-2"]
        security_group_ids = ["sg-1"]
        target_groups = {
          "web" = { port = 3000 }
        }
        listeners = {
          "https" = {
            port     = 443
            protocol = "HTTPS"
            default_action = {
              type             = "forward"
              target_group_key = "web"
            }
          }
        }
      }
    }
  }

  expect_failures = [
    var.albs
  ]
}
