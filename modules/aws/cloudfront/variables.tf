variable "default_tags" {
  description = "Tags padrão aplicadas a todos os recursos AWS que suportam tags"
  type        = map(string)
  default     = {}
}

variable "vpc_origins" {
  description = "Mapa de CloudFront VPC Origins para conectar de forma privada a um ALB/NLB interno dentro da VPC"
  type = map(object({
    name                   = optional(string)
    arn                    = string
    http_port              = optional(number, 80)
    https_port             = optional(number, 443)
    origin_protocol_policy = optional(string, "http-only")
    origin_ssl_protocols   = optional(set(string), ["TLSv1.2"])
    tags                   = optional(map(string), {})
  }))
  default = {}

  # Validação 1: ARN e origin_protocol_policy válidos
  validation {
    condition = alltrue([
      for k, v in var.vpc_origins :
      can(regex("^arn:aws[a-z-]*:elasticloadbalancing:.+$", v.arn)) &&
      contains(["http-only", "https-only", "match-viewer"], v.origin_protocol_policy) &&
      length(v.origin_ssl_protocols) > 0
    ])
    error_message = "Erro de configuração: Todo 'vpc_origins' exige um ARN ELB válido, 'origin_protocol_policy' ('http-only', 'https-only' ou 'match-viewer') e ao menos um protocolo SSL."
  }
}

variable "origin_access_controls" {
  description = "Mapa de Origin Access Controls (OAC) do CloudFront (ex.: para assets estáticos em S3)"
  type = map(object({
    name                              = optional(string)
    description                       = optional(string, "OAC gerenciado via Terraform")
    origin_access_control_origin_type = optional(string, "s3")
    signing_behavior                  = optional(string, "always")
    signing_protocol                  = optional(string, "sigv4")
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, o in var.origin_access_controls :
      contains(["s3", "mediastore", "mediapackagev2", "lambda"], o.origin_access_control_origin_type) &&
      contains(["always", "never", "no-override"], o.signing_behavior)
    ])
    error_message = "Erro de configuração: 'origin_access_control_origin_type' e 'signing_behavior' inválidos."
  }
}

variable "response_headers_policies" {
  description = "Mapa de políticas de Response Headers de segurança (HSTS, CSP, X-Frame-Options, nosniff, Referrer-Policy)"
  type = map(object({
    name                    = optional(string)
    comment                 = optional(string, "Security headers policy gerenciada via Terraform")
    hsts_max_age_sec        = optional(number, 31536000)
    hsts_include_subdomains = optional(bool, true)
    hsts_preload            = optional(bool, true)
    content_type_options    = optional(bool, true)
    frame_option            = optional(string, "DENY")
    referrer_policy         = optional(string, "strict-origin-when-cross-origin")
    xss_protection          = optional(bool, true)
    content_security_policy = optional(string, null)
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, p in var.response_headers_policies :
      contains(["DENY", "SAMEORIGIN"], p.frame_option) &&
      p.hsts_max_age_sec >= 0
    ])
    error_message = "Erro de configuração: 'frame_option' deve ser 'DENY' ou 'SAMEORIGIN' e 'hsts_max_age_sec' >= 0."
  }
}

variable "distributions" {
  description = "Mapa contendo a configuração das distribuições CloudFront com VPC Origin/OAC, WAFv2 e TLS"
  type = map(object({
    enabled                   = optional(bool, true)
    is_ipv6_enabled           = optional(bool, true)
    comment                   = optional(string, "Distribuição CloudFront gerenciada via Terraform")
    default_root_object       = optional(string, null)
    price_class               = optional(string, "PriceClass_100")
    http_version              = optional(string, "http2and3")
    aliases                   = optional(set(string), [])
    web_acl_id                = optional(string, null)
    acm_certificate_arn       = optional(string, null)
    minimum_protocol_version  = optional(string, "TLSv1.2_2021")
    geo_restriction_type      = optional(string, "none")
    geo_restriction_locations = optional(set(string), [])
    tags                      = optional(map(string), {})

    origins = map(object({
      domain_name               = string
      origin_path               = optional(string, "")
      vpc_origin_key            = optional(string, null)
      vpc_origin_id             = optional(string, null)
      origin_read_timeout       = optional(number, 30)
      origin_keepalive_timeout  = optional(number, 5)
      origin_access_control_key = optional(string, null)
      origin_access_control_id  = optional(string, null)
      custom_headers            = optional(map(string), {})

      custom_origin_config = optional(object({
        http_port              = optional(number, 80)
        https_port             = optional(number, 443)
        origin_protocol_policy = optional(string, "https-only")
        origin_ssl_protocols   = optional(set(string), ["TLSv1.2"])
      }), null)
    }))

    default_cache_behavior = object({
      target_origin_id            = string
      allowed_methods             = optional(list(string), ["GET", "HEAD", "OPTIONS", "PUT", "POST", "PATCH", "DELETE"])
      cached_methods              = optional(list(string), ["GET", "HEAD"])
      viewer_protocol_policy      = optional(string, "redirect-to-https")
      compress                    = optional(bool, true)
      cache_policy_id             = optional(string, "4135ea2d-6df8-44a3-9df3-4b5a84be39ad") # Managed-CachingDisabled
      origin_request_policy_id    = optional(string, "216adef6-5c7f-47e4-b989-5492eafa07d3") # Managed-AllViewer
      response_headers_policy_key = optional(string, null)
      response_headers_policy_id  = optional(string, null)
    })

    ordered_cache_behaviors = optional(list(object({
      path_pattern                = string
      target_origin_id            = string
      allowed_methods             = optional(list(string), ["GET", "HEAD", "OPTIONS"])
      cached_methods              = optional(list(string), ["GET", "HEAD"])
      viewer_protocol_policy      = optional(string, "redirect-to-https")
      compress                    = optional(bool, true)
      cache_policy_id             = optional(string, "658327ea-f89d-4fab-a63d-7e88639e58f9") # Managed-CachingOptimized
      origin_request_policy_id    = optional(string, null)
      response_headers_policy_key = optional(string, null)
      response_headers_policy_id  = optional(string, null)
    })), [])
  }))
  default = {}

  # Validação 1: Origins não vazias e target_origin_id válidos
  validation {
    condition = alltrue([
      for k, d in var.distributions :
      length(d.origins) > 0 &&
      contains(keys(d.origins), d.default_cache_behavior.target_origin_id) &&
      alltrue([
        for ob in d.ordered_cache_behaviors :
        contains(keys(d.origins), ob.target_origin_id)
      ])
    ])
    error_message = "Erro de configuração: Toda distribuição exige ao menos uma origem em 'origins' e todo 'target_origin_id' deve existir nesse mapa."
  }

  # Validação 2: viewer_protocol_policy nunca permite HTTP puro (allow-all proibido)
  validation {
    condition = alltrue([
      for k, d in var.distributions :
      contains(["redirect-to-https", "https-only"], d.default_cache_behavior.viewer_protocol_policy) &&
      alltrue([
        for ob in d.ordered_cache_behaviors :
        contains(["redirect-to-https", "https-only"], ob.viewer_protocol_policy)
      ])
    ])
    error_message = "Erro de configuração: Por segurança, 'viewer_protocol_policy' deve ser 'redirect-to-https' ou 'https-only' (HTTP puro não é permitido)."
  }

  # Validação 3: Referências válidas a vpc_origin_key, origin_access_control_key e response_headers_policy_key
  validation {
    condition = alltrue(flatten([
      for k, d in var.distributions : concat(
        [
          for ok, o in d.origins :
          (o.vpc_origin_key == null ? true : contains(keys(var.vpc_origins), o.vpc_origin_key)) &&
          (o.origin_access_control_key == null ? true : contains(keys(var.origin_access_controls), o.origin_access_control_key))
        ],
        [
          d.default_cache_behavior.response_headers_policy_key == null ? true : contains(keys(var.response_headers_policies), d.default_cache_behavior.response_headers_policy_key)
        ],
        [
          for ob in d.ordered_cache_behaviors :
          ob.response_headers_policy_key == null ? true : contains(keys(var.response_headers_policies), ob.response_headers_policy_key)
        ]
      )
    ]))
    error_message = "Erro de configuração: Chaves 'vpc_origin_key', 'origin_access_control_key' ou 'response_headers_policy_key' devem existir nos mapas correspondentes do módulo."
  }

  # Validação 4: Aliases customizados exigem acm_certificate_arn e TLS mínimo seguro
  validation {
    condition = alltrue([
      for k, d in var.distributions :
      (length(d.aliases) > 0 ? d.acm_certificate_arn != null : true) &&
      contains(["TLSv1.2_2021", "TLSv1.3_2025"], d.minimum_protocol_version) &&
      contains(["none", "whitelist", "blacklist"], d.geo_restriction_type)
    ])
    error_message = "Erro de configuração: Distribuições com 'aliases' exigem 'acm_certificate_arn' (em us-east-1), 'minimum_protocol_version' em ['TLSv1.2_2021', 'TLSv1.3_2025'] e 'geo_restriction_type' válido."
  }
}
