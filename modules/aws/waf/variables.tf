variable "default_tags" {
  description = "Tags padrão aplicadas a todos os recursos AWS que suportam tags"
  type        = map(string)
  default     = {}
}

variable "ip_sets" {
  description = "Mapa de IP Sets do AWS WAFv2 reutilizáveis entre Web ACLs"
  type = map(object({
    name               = optional(string)
    description        = optional(string, "IP Set WAFv2 gerenciado via Terraform")
    scope              = string
    region             = optional(string, null)
    ip_address_version = optional(string, "IPV4")
    addresses          = optional(set(string), [])
    tags               = optional(map(string), {})
  }))
  default = {}

  # Validação 1: scope, região CLOUDFRONT e versão IP válidos
  validation {
    condition = alltrue([
      for k, s in var.ip_sets :
      contains(["REGIONAL", "CLOUDFRONT"], s.scope) &&
      contains(["IPV4", "IPV6"], s.ip_address_version) &&
      (s.scope == "CLOUDFRONT" ? coalesce(s.region, "us-east-1") == "us-east-1" : true)
    ])
    error_message = "Erro de configuração: Em 'ip_sets', 'scope' deve ser 'REGIONAL' ou 'CLOUDFRONT' (que exige 'us-east-1'), e 'ip_address_version' deve ser 'IPV4' ou 'IPV6'."
  }
}

variable "web_acls" {
  description = "Mapa contendo a configuração de Web ACLs do AWS WAFv2 (CloudFront ou Regional) com Managed Rules, Rate Limiting, IP Sets e Geo Blocking"
  type = map(object({
    name                       = optional(string)
    description                = optional(string, "WAFv2 Web ACL gerenciada via Terraform")
    scope                      = string
    region                     = optional(string, null)
    default_action             = optional(string, "allow")
    cloudwatch_metrics_enabled = optional(bool, true)
    sampled_requests_enabled   = optional(bool, true)
    tags                       = optional(map(string), {})

    managed_rules = optional(map(object({
      priority              = number
      name                  = string
      vendor_name           = optional(string, "AWS")
      override_action       = optional(string, "none")
      rule_action_overrides = optional(map(string), {})
    })), {})

    rate_limit_rules = optional(map(object({
      priority              = number
      limit                 = number
      evaluation_window_sec = optional(number, 300)
      aggregate_key_type    = optional(string, "IP")
      action                = optional(string, "block")
    })), {})

    ip_rules = optional(map(object({
      priority   = number
      action     = string
      ip_set_key = optional(string, null)
      ip_set_arn = optional(string, null)
    })), {})

    geo_rules = optional(map(object({
      priority      = number
      action        = string
      country_codes = set(string)
    })), {})
  }))
  default = {}

  # Validação 1: scope, região CLOUDFRONT (us-east-1) e default_action válidos
  validation {
    condition = alltrue([
      for k, w in var.web_acls :
      contains(["REGIONAL", "CLOUDFRONT"], w.scope) &&
      contains(["allow", "block"], w.default_action) &&
      (w.scope == "CLOUDFRONT" ? coalesce(w.region, "us-east-1") == "us-east-1" : true)
    ])
    error_message = "Erro de configuração: 'scope' deve ser 'REGIONAL' ou 'CLOUDFRONT' (que exige 'region = \"us-east-1\"' ou omitido) e 'default_action' deve ser 'allow' ou 'block'."
  }

  # Validação 2: Prioridades únicas entre todas as regras de uma mesma Web ACL
  validation {
    condition = alltrue([
      for k, w in var.web_acls :
      length(distinct(concat(
        [for rk, r in w.managed_rules : r.priority],
        [for rk, r in w.rate_limit_rules : r.priority],
        [for rk, r in w.ip_rules : r.priority],
        [for rk, r in w.geo_rules : r.priority]
        ))) == (
        length(w.managed_rules) +
        length(w.rate_limit_rules) +
        length(w.ip_rules) +
        length(w.geo_rules)
      )
    ])
    error_message = "Erro de configuração: Todas as regras dentro de uma mesma Web ACL devem possuir prioridades numéricas distintas."
  }

  # Validação 3: Valida valores de managed_rules, rate_limit_rules, ip_rules e geo_rules
  validation {
    condition = alltrue(flatten([
      for k, w in var.web_acls : concat(
        [for rk, r in w.managed_rules : contains(["none", "count"], r.override_action) && alltrue([for ok, ov in r.rule_action_overrides : contains(["allow", "block", "count"], ov)])],
        [for rk, r in w.rate_limit_rules : r.limit >= 10 && contains([60, 120, 300, 600], r.evaluation_window_sec) && contains(["IP", "FORWARDED_IP", "CONSTANT"], r.aggregate_key_type) && contains(["block", "count"], r.action)],
        [for rk, r in w.ip_rules : contains(["allow", "block", "count"], r.action) && ((r.ip_set_key != null) != (r.ip_set_arn != null)) && (r.ip_set_key != null ? contains(keys(var.ip_sets), r.ip_set_key) : true)],
        [for rk, r in w.geo_rules : contains(["allow", "block", "count"], r.action) && length(r.country_codes) > 0]
      )
    ]))
    error_message = "Erro de configuração: Verifique override_action ('none'/'count'), rate_limit (limit >= 10, evaluation_window_sec em [60,120,300,600]), ip_rules ('ip_set_key' válido ou 'ip_set_arn') e geo_rules ('country_codes' não vazio)."
  }
}
