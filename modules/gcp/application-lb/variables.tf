variable "default_labels" {
  description = "Labels padrão aplicadas a todos os recursos GCP que suportam labels"
  type        = map(string)
  default     = {}
}

variable "serverless_negs" {
  description = "Mapa de Serverless Network Endpoint Groups (NEGs) apontando para serviços Cloud Run"
  type = map(object({
    project_id             = string
    region                 = string
    name                   = optional(string)
    cloud_run_service_name = string
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, n in var.serverless_negs :
      can(regex("^[a-z]([-a-z0-9]{0,61}[a-z0-9])?$", coalesce(n.name, k))) &&
      trimspace(n.cloud_run_service_name) != ""
    ])
    error_message = "Erro de configuração: Todo Serverless NEG exige nome RFC1035 válido e 'cloud_run_service_name' não vazio."
  }
}

variable "external_lbs" {
  description = "Mapa de Global External Application Load Balancers (EXTERNAL_MANAGED) com Managed SSL, Cloud Armor, CDN/IAP opcionais e redirect HTTP->HTTPS"
  type = map(object({
    project_id               = string
    name                     = optional(string)
    create_static_ip         = optional(bool, true)
    ip_address               = optional(string, null)
    managed_ssl_domains      = optional(set(string), [])
    existing_certificate_ids = optional(list(string), [])
    enable_http_redirect     = optional(bool, true)
    default_backend_key      = string
    labels                   = optional(map(string), {})

    backends = map(object({
      serverless_neg_key      = optional(string, null)
      serverless_neg_id       = optional(string, null)
      protocol                = optional(string, "HTTPS")
      security_policy         = optional(string, null)
      enable_cdn              = optional(bool, false)
      custom_response_headers = optional(list(string), [])
      custom_request_headers  = optional(list(string), [])
      log_enable              = optional(bool, true)
      log_sample_rate         = optional(number, 1.0)

      iap = optional(object({
        enabled              = optional(bool, true)
        oauth2_client_id     = string
        oauth2_client_secret = string
      }), null)
    }))

    host_rules = optional(list(object({
      hosts        = set(string)
      path_matcher = string
    })), [])

    path_matchers = optional(map(object({
      default_backend_key = string
      path_rules = optional(list(object({
        paths       = set(string)
        backend_key = string
      })), [])
    })), {})
  }))
  default = {}

  # Validação 1: Nome RFC1035, certificados SSL obrigatórios e IP consistente
  validation {
    condition = alltrue([
      for k, lb in var.external_lbs :
      can(regex("^[a-z]([-a-z0-9]{0,61}[a-z0-9])?$", coalesce(lb.name, k))) &&
      (length(lb.managed_ssl_domains) > 0 || length(lb.existing_certificate_ids) > 0) &&
      (lb.create_static_ip ? lb.ip_address == null : lb.ip_address != null)
    ])
    error_message = "Erro de configuração: Todo External LB exige nome RFC1035 válido, ao menos um certificado SSL ('managed_ssl_domains' ou 'existing_certificate_ids') e 'create_static_ip = true' ou 'ip_address' explícito."
  }

  # Validação 2: Backends não vazios, referências válidas a Serverless NEGs, default_backend_key e path_matchers
  validation {
    condition = alltrue([
      for k, lb in var.external_lbs :
      length(lb.backends) > 0 &&
      contains(keys(lb.backends), lb.default_backend_key) &&
      alltrue([
        for bk, b in lb.backends :
        ((b.serverless_neg_key != null) != (b.serverless_neg_id != null)) &&
        (b.serverless_neg_key != null ? contains(keys(var.serverless_negs), b.serverless_neg_key) : true) &&
        contains(["HTTP", "HTTPS"], b.protocol)
      ]) &&
      alltrue([
        for hr in lb.host_rules :
        length(hr.hosts) > 0 && contains(keys(lb.path_matchers), hr.path_matcher)
      ]) &&
      alltrue([
        for pmk, pm in lb.path_matchers :
        contains(keys(lb.backends), pm.default_backend_key) &&
        alltrue([for pr in pm.path_rules : length(pr.paths) > 0 && contains(keys(lb.backends), pr.backend_key)])
      ])
    ])
    error_message = "Erro de configuração: Verifique 'backends' (apontando para 'serverless_neg_key' ou 'serverless_neg_id'), 'default_backend_key', 'host_rules' e 'path_matchers'."
  }
}

variable "internal_lbs" {
  description = "Mapa opcional de Regional Internal Application Load Balancers (INTERNAL_MANAGED) para roteamento L7 interno"
  type = map(object({
    project_id          = string
    region              = string
    name                = optional(string)
    network             = string
    subnetwork          = string
    ip_address          = optional(string, null)
    port                = optional(number, 80)
    ssl_certificate_ids = optional(list(string), [])
    default_backend_key = string
    labels              = optional(map(string), {})

    backends = map(object({
      serverless_neg_key = optional(string, null)
      serverless_neg_id  = optional(string, null)
      protocol           = optional(string, "HTTPS")
      security_policy    = optional(string, null)
      log_enable         = optional(bool, true)
      log_sample_rate    = optional(number, 1.0)
    }))

    host_rules = optional(list(object({
      hosts        = set(string)
      path_matcher = string
    })), [])

    path_matchers = optional(map(object({
      default_backend_key = string
      path_rules = optional(list(object({
        paths       = set(string)
        backend_key = string
      })), [])
    })), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, lb in var.internal_lbs :
      can(regex("^[a-z]([-a-z0-9]{0,61}[a-z0-9])?$", coalesce(lb.name, k))) &&
      length(lb.backends) > 0 &&
      contains(keys(lb.backends), lb.default_backend_key) &&
      alltrue([
        for bk, b in lb.backends :
        ((b.serverless_neg_key != null) != (b.serverless_neg_id != null)) &&
        (b.serverless_neg_key != null ? contains(keys(var.serverless_negs), b.serverless_neg_key) : true)
      ])
    ])
    error_message = "Erro de configuração: Todo Internal LB exige nome RFC1035, 'backends' válidos apontando para Serverless NEGs e 'default_backend_key' existente."
  }
}
