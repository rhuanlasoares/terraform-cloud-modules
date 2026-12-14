# Políticas de segurança do Google Cloud Armor
resource "google_compute_security_policy" "this" {
  for_each = local.security_policies

  project     = each.value.project_id
  name        = each.value.name
  description = each.value.description
  type        = each.value.type

  dynamic "adaptive_protection_config" {
    for_each = each.value.adaptive_protection != null ? [each.value.adaptive_protection] : []
    content {
      layer_7_ddos_defense_config {
        enable          = adaptive_protection_config.value.enable
        rule_visibility = adaptive_protection_config.value.rule_visibility
      }
    }
  }

  # Regra padrão obrigatória (prioridade 2147483647)
  rule {
    action      = each.value.default_action
    priority    = 2147483647
    description = "Default rule"

    match {
      versioned_expr = "SRC_IPS_V1"
      config {
        src_ip_ranges = ["*"]
      }
    }
  }

  # Regras WAF pré-configuradas (OWASP ModSecurity CRS)
  dynamic "rule" {
    for_each = each.value.preconfigured_waf_rules
    content {
      action      = rule.value.action
      priority    = rule.value.priority
      description = rule.value.description
      preview     = rule.value.preview

      match {
        expr {
          expression = rule.value.expression
        }
      }
    }
  }

  # Regras de Rate Limiting / Ban
  dynamic "rule" {
    for_each = each.value.rate_limit_rules
    content {
      action      = rule.value.action
      priority    = rule.value.priority
      description = coalesce(rule.value.description, "Rate limit rule: ${rule.key}")
      preview     = rule.value.preview

      match {
        versioned_expr = "SRC_IPS_V1"
        config {
          src_ip_ranges = tolist(rule.value.src_ip_ranges)
        }
      }

      rate_limit_options {
        conform_action   = "allow"
        exceed_action    = rule.value.exceed_action
        enforce_on_key   = rule.value.enforce_on_key
        ban_duration_sec = rule.value.ban_duration_sec

        rate_limit_threshold {
          count        = rule.value.count
          interval_sec = rule.value.interval_sec
        }
      }
    }
  }

  # Regras por CIDR de IP
  dynamic "rule" {
    for_each = each.value.ip_rules
    content {
      action      = rule.value.action
      priority    = rule.value.priority
      description = coalesce(rule.value.description, "IP rule: ${rule.key}")
      preview     = rule.value.preview

      match {
        versioned_expr = "SRC_IPS_V1"
        config {
          src_ip_ranges = tolist(rule.value.src_ip_ranges)
        }
      }
    }
  }

  # Regras customizadas com expressões CEL (ex.: bloqueio geográfico via origin.region_code)
  dynamic "rule" {
    for_each = each.value.custom_rules
    content {
      action      = rule.value.action
      priority    = rule.value.priority
      description = coalesce(rule.value.description, "Custom CEL rule: ${rule.key}")
      preview     = rule.value.preview

      match {
        expr {
          expression = rule.value.expression
        }
      }
    }
  }
}
