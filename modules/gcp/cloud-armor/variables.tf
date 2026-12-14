variable "security_policies" {
  description = "Mapa contendo políticas de segurança do Google Cloud Armor (WAF OWASP pré-configurado, Rate Limiting, filtros de IP, CEL customizado e Adaptive Protection)"
  type = map(object({
    project_id     = string
    name           = optional(string)
    description    = optional(string, "Política Cloud Armor gerenciada via Terraform")
    type           = optional(string, "CLOUD_ARMOR")
    default_action = optional(string, "allow")

    adaptive_protection = optional(object({
      enable          = optional(bool, true)
      rule_visibility = optional(string, "STANDARD")
    }), null)

    preconfigured_waf_rules = optional(map(object({
      priority          = number
      action            = optional(string, "deny(403)")
      waf_rule_set      = string
      sensitivity_level = optional(number, null)
      description       = optional(string)
      preview           = optional(bool, false)
    })), {})

    rate_limit_rules = optional(map(object({
      priority         = number
      action           = optional(string, "rate_based_ban")
      count            = number
      interval_sec     = optional(number, 60)
      exceed_action    = optional(string, "deny(429)")
      enforce_on_key   = optional(string, "IP")
      ban_duration_sec = optional(number, null)
      src_ip_ranges    = optional(set(string), ["*"])
      description      = optional(string)
      preview          = optional(bool, false)
    })), {})

    ip_rules = optional(map(object({
      priority      = number
      action        = string
      src_ip_ranges = set(string)
      description   = optional(string)
      preview       = optional(bool, false)
    })), {})

    custom_rules = optional(map(object({
      priority    = number
      action      = string
      expression  = string
      description = optional(string)
      preview     = optional(bool, false)
    })), {})
  }))
  default = {}

  # Validação 1: Nome RFC1035, type e default_action válidos
  validation {
    condition = alltrue([
      for k, p in var.security_policies :
      can(regex("^[a-z]([-a-z0-9]{0,61}[a-z0-9])?$", coalesce(p.name, k))) &&
      contains(["CLOUD_ARMOR", "CLOUD_ARMOR_EDGE", "CLOUD_ARMOR_INTERNAL_MANAGED"], p.type) &&
      contains(["allow", "deny(403)", "deny(404)", "deny(502)"], p.default_action) &&
      (p.adaptive_protection == null ? true : contains(["STANDARD", "PREMIUM"], p.adaptive_protection.rule_visibility))
    ])
    error_message = "Erro de configuração: Nome deve seguir padrão RFC1035, 'type' deve ser 'CLOUD_ARMOR', 'CLOUD_ARMOR_EDGE' ou 'CLOUD_ARMOR_INTERNAL_MANAGED' e 'default_action' válido."
  }

  # Validação 2: Prioridades únicas e estritamente menores que 2147483647 (reservada à regra padrão)
  validation {
    condition = alltrue([
      for k, p in var.security_policies : (
        length(distinct(concat(
          [for rk, r in p.preconfigured_waf_rules : r.priority],
          [for rk, r in p.rate_limit_rules : r.priority],
          [for rk, r in p.ip_rules : r.priority],
          [for rk, r in p.custom_rules : r.priority]
          ))) == (
          length(p.preconfigured_waf_rules) +
          length(p.rate_limit_rules) +
          length(p.ip_rules) +
          length(p.custom_rules)
        ) &&
        alltrue([
          for pr in concat(
            [for rk, r in p.preconfigured_waf_rules : r.priority],
            [for rk, r in p.rate_limit_rules : r.priority],
            [for rk, r in p.ip_rules : r.priority],
            [for rk, r in p.custom_rules : r.priority]
          ) : pr >= 0 && pr < 2147483647
        ])
      )
    ])
    error_message = "Erro de configuração: Todas as regras em uma política Cloud Armor devem ter prioridades únicas entre 0 e 2147483646."
  }

  # Validação 3: Valida parâmetros de WAF, Rate Limit, IP e Custom Rules
  validation {
    condition = alltrue(flatten([
      for k, p in var.security_policies : concat(
        [for rk, r in p.preconfigured_waf_rules : trimspace(r.waf_rule_set) != "" && (r.sensitivity_level == null ? true : (r.sensitivity_level >= 1 && r.sensitivity_level <= 4))],
        [for rk, r in p.rate_limit_rules : contains(["rate_based_ban", "throttle"], r.action) && r.count > 0 && r.interval_sec > 0 && length(r.src_ip_ranges) > 0 && (r.action == "throttle" ? r.ban_duration_sec == null : true)],
        [for rk, r in p.ip_rules : length(r.src_ip_ranges) > 0 && length(r.src_ip_ranges) <= 10],
        [for rk, r in p.custom_rules : trimspace(r.expression) != ""]
      )
    ]))
    error_message = "Erro de configuração: Verifique waf_rule_set/sensitivity_level (1-4), rate_limit_rules (action 'rate_based_ban'/'throttle', ban_duration_sec apenas para rate_based_ban), ip_rules (1-10 CIDRs por regra) e custom_rules (expression não vazia)."
  }
}
