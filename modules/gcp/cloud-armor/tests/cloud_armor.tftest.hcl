mock_provider "google" {}

# Cenário 1: Política Cloud Armor com WAF, Rate Limit, IP, CEL e Adaptive Protection
run "cria_politica_cloud_armor_completa" {
  command = plan

  variables {
    security_policies = {
      "armor-prod" = {
        project_id = "prj-test-123"
        adaptive_protection = {
          enable = true
        }
        preconfigured_waf_rules = {
          "sqli" = {
            priority          = 1000
            waf_rule_set      = "sqli-v33-stable"
            sensitivity_level = 2
          }
        }
        rate_limit_rules = {
          "rl" = {
            priority         = 2000
            action           = "rate_based_ban"
            count            = 100
            interval_sec     = 60
            ban_duration_sec = 120
          }
        }
        ip_rules = {
          "bad-ip" = {
            priority      = 100
            action        = "deny(403)"
            src_ip_ranges = ["203.0.113.10/32"]
          }
        }
        custom_rules = {
          "geo" = {
            priority   = 3000
            action     = "deny(403)"
            expression = "origin.region_code == 'KP'"
          }
        }
      }
    }
  }

  assert {
    condition     = length(google_compute_security_policy.this) == 1
    error_message = "Deveria planejar 1 política Cloud Armor."
  }

  assert {
    condition     = google_compute_security_policy.this["armor-prod"].name == "armor-prod" && google_compute_security_policy.this["armor-prod"].type == "CLOUD_ARMOR" && google_compute_security_policy.this["armor-prod"].adaptive_protection_config[0].layer_7_ddos_defense_config[0].enable == true
    error_message = "A política Cloud Armor deveria configurar nome, tipo e Adaptive Protection corretamente."
  }

  assert {
    condition     = length(local.security_policies["armor-prod"].preconfigured_waf_rules) == 1 && length(local.security_policies["armor-prod"].rate_limit_rules) == 1 && length(local.security_policies["armor-prod"].ip_rules) == 1 && length(local.security_policies["armor-prod"].custom_rules) == 1
    error_message = "Deveriam ser processadas 1 regra WAF, 1 rate limit, 1 IP e 1 customizada."
  }
}

# Cenário 2: Mapa vazio não deve falhar
run "aceita_mapa_vazio" {
  command = plan

  variables {
    security_policies = {}
  }

  assert {
    condition     = length(google_compute_security_policy.this) == 0
    error_message = "Nenhuma política deveria ser criada quando security_policies está vazio."
  }
}

# Cenário 3: Teste negativo - Prioridades duplicadas
run "falha_prioridade_duplicada" {
  command = plan

  variables {
    security_policies = {
      "armor-dup" = {
        project_id = "prj-test-123"
        preconfigured_waf_rules = {
          "sqli" = { priority = 1000, waf_rule_set = "sqli-v33-stable" }
        }
        custom_rules = {
          "geo" = { priority = 1000, action = "deny(403)", expression = "origin.region_code == 'KP'" }
        }
      }
    }
  }

  expect_failures = [
    var.security_policies
  ]
}

# Cenário 4: Teste negativo - throttle com ban_duration_sec
run "falha_throttle_com_ban" {
  command = plan

  variables {
    security_policies = {
      "armor-invalid-rl" = {
        project_id = "prj-test-123"
        rate_limit_rules = {
          "rl" = {
            priority         = 100
            action           = "throttle"
            count            = 50
            ban_duration_sec = 60
          }
        }
      }
    }
  }

  expect_failures = [
    var.security_policies
  ]
}
