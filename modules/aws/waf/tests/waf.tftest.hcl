mock_provider "aws" {}

# Cenário 1: Cria Web ACL CloudFront (automático us-east-1) e IP Set
run "cria_waf_cloudfront_e_regional" {
  command = plan

  variables {
    default_tags = {
      managed_by = "terraform"
      env        = "default"
    }
    ip_sets = {
      "blocklist" = {
        scope     = "CLOUDFRONT"
        addresses = ["203.0.113.5/32"]
      }
    }
    web_acls = {
      "edge-waf" = {
        scope = "CLOUDFRONT"
        tags = {
          env = "prod"
        }
        ip_rules = {
          "deny-ipset" = {
            priority   = 1
            action     = "block"
            ip_set_key = "blocklist"
          }
        }
        managed_rules = {
          "common" = {
            priority = 10
            name     = "AWSManagedRulesCommonRuleSet"
          }
        }
        rate_limit_rules = {
          "rl" = {
            priority = 20
            limit    = 500
          }
        }
        geo_rules = {
          "geo" = {
            priority      = 30
            action        = "block"
            country_codes = ["KP"]
          }
        }
      }
    }
  }

  assert {
    condition     = length(aws_wafv2_ip_set.this) == 1 && length(aws_wafv2_web_acl.this) == 1
    error_message = "Deveria planejar 1 IP Set e 1 Web ACL."
  }

  assert {
    condition     = aws_wafv2_web_acl.this["edge-waf"].region == "us-east-1" && aws_wafv2_web_acl.this["edge-waf"].tags["env"] == "prod"
    error_message = "Web ACL CLOUDFRONT deveria forçar region = us-east-1 e mesclar tags."
  }
}

# Cenário 2: Mapas vazios não devem falhar
run "aceita_mapas_vazios" {
  command = plan

  variables {
    ip_sets  = {}
    web_acls = {}
  }

  assert {
    condition     = length(aws_wafv2_ip_set.this) == 0 && length(aws_wafv2_web_acl.this) == 0
    error_message = "Nenhum recurso deveria ser criado quando os mapas estão vazios."
  }
}

# Cenário 3: Teste negativo - Prioridades duplicadas na mesma Web ACL
run "falha_prioridade_duplicada" {
  command = plan

  variables {
    web_acls = {
      "duplicada" = {
        scope = "REGIONAL"
        managed_rules = {
          "r1" = { priority = 10, name = "AWSManagedRulesCommonRuleSet" }
        }
        rate_limit_rules = {
          "r2" = { priority = 10, limit = 500 }
        }
      }
    }
  }

  expect_failures = [
    var.web_acls
  ]
}

# Cenário 4: Teste negativo - CLOUDFRONT em região diferente de us-east-1
run "falha_cloudfront_regiao_invalida" {
  command = plan

  variables {
    web_acls = {
      "cf-regiao-errada" = {
        scope  = "CLOUDFRONT"
        region = "sa-east-1"
      }
    }
  }

  expect_failures = [
    var.web_acls
  ]
}
