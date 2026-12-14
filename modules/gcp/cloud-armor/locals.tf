locals {
  security_policies = {
    for k, p in var.security_policies : k => {
      project_id          = p.project_id
      name                = coalesce(p.name, k)
      description         = p.description
      type                = p.type
      default_action      = p.default_action
      adaptive_protection = p.adaptive_protection
      rate_limit_rules    = p.rate_limit_rules
      ip_rules            = p.ip_rules
      custom_rules        = p.custom_rules

      preconfigured_waf_rules = {
        for rk, r in p.preconfigured_waf_rules : rk => {
          priority    = r.priority
          action      = r.action
          description = coalesce(r.description, "WAF rule: ${rk}")
          preview     = r.preview
          expression = (
            r.sensitivity_level != null
            ? "evaluatePreconfiguredWaf('${r.waf_rule_set}', {'sensitivity': ${r.sensitivity_level}})"
            : "evaluatePreconfiguredWaf('${r.waf_rule_set}')"
          )
        }
      }
    }
  }
}
