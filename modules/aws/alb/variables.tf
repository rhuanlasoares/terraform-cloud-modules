variable "default_tags" {
  description = "Tags padrão aplicadas a todos os recursos AWS que suportam tags"
  type        = map(string)
  default     = {}
}

variable "albs" {
  description = "Mapa contendo a configuração de Application Load Balancers (internos ou regionais), Target Groups, Listeners, Regras de roteamento e WAFv2 opcional"
  type = map(object({
    name                       = optional(string)
    region                     = optional(string, null)
    vpc_id                     = string
    subnet_ids                 = set(string)
    security_group_ids         = set(string)
    internal                   = optional(bool, true)
    idle_timeout               = optional(number, 60)
    enable_deletion_protection = optional(bool, false)
    drop_invalid_header_fields = optional(bool, true)
    desync_mitigation_mode     = optional(string, "defensive")
    waf_acl_arn                = optional(string, null)
    tags                       = optional(map(string), {})

    access_logs = optional(object({
      bucket  = string
      prefix  = optional(string, null)
      enabled = optional(bool, true)
    }), null)

    target_groups = optional(map(object({
      name                 = optional(string)
      port                 = number
      protocol             = optional(string, "HTTP")
      protocol_version     = optional(string, "HTTP1")
      target_type          = optional(string, "ip")
      deregistration_delay = optional(number, 30)
      tags                 = optional(map(string), {})

      health_check = optional(object({
        enabled             = optional(bool, true)
        path                = optional(string, "/health")
        port                = optional(string, "traffic-port")
        protocol            = optional(string, "HTTP")
        matcher             = optional(string, "200-399")
        interval            = optional(number, 30)
        timeout             = optional(number, 5)
        healthy_threshold   = optional(number, 2)
        unhealthy_threshold = optional(number, 3)
      }), {})

      stickiness = optional(object({
        enabled         = optional(bool, false)
        type            = optional(string, "lb_cookie")
        cookie_duration = optional(number, 86400)
      }), null)
    })), {})

    listeners = optional(map(object({
      port            = number
      protocol        = optional(string, "HTTPS")
      ssl_policy      = optional(string, "ELBSecurityPolicy-TLS13-1-2-2021-06")
      certificate_arn = optional(string, null)
      tags            = optional(map(string), {})

      default_action = object({
        type             = string
        target_group_key = optional(string, null)
        target_group_arn = optional(string, null)

        redirect = optional(object({
          port        = optional(string, "443")
          protocol    = optional(string, "HTTPS")
          status_code = optional(string, "HTTP_301")
        }), null)

        fixed_response = optional(object({
          content_type = optional(string, "text/plain")
          message_body = optional(string, "Forbidden")
          status_code  = optional(string, "403")
        }), null)
      })
    })), {})

    listener_rules = optional(map(object({
      listener_key     = string
      priority         = number
      target_group_key = optional(string, null)
      target_group_arn = optional(string, null)
      host_headers     = optional(list(string), [])
      path_patterns    = optional(list(string), [])
      http_headers = optional(list(object({
        name   = string
        values = list(string)
      })), [])
      tags = optional(map(string), {})
    })), {})
  }))
  default = {}

  # Validação 1: Pelo menos 2 subnets e 1 SG, e desync_mitigation_mode válido
  validation {
    condition = alltrue([
      for k, a in var.albs :
      length(a.subnet_ids) >= 2 &&
      length(a.security_group_ids) >= 1 &&
      contains(["monitor", "defensive", "strictest"], a.desync_mitigation_mode)
    ])
    error_message = "Erro de configuração: Todo ALB exige ao menos 2 'subnet_ids', 1 'security_group_ids' e 'desync_mitigation_mode' válido ('monitor', 'defensive', 'strictest')."
  }

  # Validação 2: ALB internet-facing (internal = false) não pode expor HTTP sem redirecionamento para HTTPS
  validation {
    condition = alltrue([
      for k, a in var.albs :
      a.internal ? true : alltrue([
        for lk, l in a.listeners :
        l.protocol == "HTTP" ? l.default_action.type == "redirect" : true
      ])
    ])
    error_message = "Erro de configuração: Em ALBs não internos (internal = false), listeners HTTP só são permitidos com 'default_action.type = \"redirect\"' para HTTPS."
  }

  # Validação 3: Listeners HTTPS exigem certificate_arn; forward exige target_group_key válido ou target_group_arn
  validation {
    condition = alltrue(flatten([
      for k, a in var.albs : [
        for lk, l in a.listeners :
        (l.protocol == "HTTPS" ? l.certificate_arn != null : true) &&
        contains(["forward", "redirect", "fixed-response"], l.default_action.type) &&
        (
          l.default_action.type == "forward" ? (
            ((l.default_action.target_group_key != null) != (l.default_action.target_group_arn != null)) &&
            (l.default_action.target_group_key != null ? contains(keys(a.target_groups), l.default_action.target_group_key) : true)
          ) : true
        ) &&
        (l.default_action.type == "redirect" ? l.default_action.redirect != null : true) &&
        (l.default_action.type == "fixed-response" ? l.default_action.fixed_response != null : true)
      ]
    ]))
    error_message = "Erro de configuração: Listeners HTTPS exigem 'certificate_arn'; ações 'forward' exigem 'target_group_key' (no mesmo ALB) ou 'target_group_arn'; ações 'redirect' e 'fixed-response' exigem seus respectivos blocos."
  }

  # Validação 4: Regras de listener referenciam listener_key e target_group válidos e possuem ao menos 1 condição
  validation {
    condition = alltrue(flatten([
      for k, a in var.albs : [
        for rk, r in a.listener_rules :
        contains(keys(a.listeners), r.listener_key) &&
        ((r.target_group_key != null) != (r.target_group_arn != null)) &&
        (r.target_group_key != null ? contains(keys(a.target_groups), r.target_group_key) : true) &&
        (length(r.host_headers) > 0 || length(r.path_patterns) > 0 || length(r.http_headers) > 0)
      ]
    ]))
    error_message = "Erro de configuração: Toda 'listener_rules' deve referenciar um 'listener_key' existente, um 'target_group_key' (ou 'target_group_arn') válido e definir ao menos uma condição ('host_headers', 'path_patterns' ou 'http_headers')."
  }
}
