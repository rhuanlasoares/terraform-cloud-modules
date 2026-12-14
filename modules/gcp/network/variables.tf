variable "default_labels" {
  description = "Labels padrão aplicadas a todos os recursos GCP que suportam labels"
  type        = map(string)
  default     = {}
}

variable "networks" {
  description = "Mapa contendo a configuração das VPCs e seus recursos opcionais (Subnets, PSA, Routers, NATs)"
  type = map(object({
    project_id                      = string
    description                     = optional(string, "VPC gerenciada via Terraform")
    routing_mode                    = optional(string, "GLOBAL")
    auto_create_subnetworks         = optional(bool, false)
    delete_default_routes_on_create = optional(bool, false)
    labels                          = optional(map(string), {})

    # Subnets (opcional, default vazio)
    subnets = optional(map(object({
      region                   = string
      ip_cidr_range            = string
      private_ip_google_access = optional(bool, null)
      purpose                  = optional(string, "PRIVATE")
      role                     = optional(string, null)
    })), {})

    # Private Services Access (opcional, default nulo)
    psa = optional(object({
      address       = string
      prefix_length = number
      labels        = optional(map(string), {})
    }), null)

    # Cloud Routers (opcional, default vazio)
    routers = optional(map(object({
      region = string
      asn    = optional(number, 64514)
    })), {})

    # Cloud NATs (opcional, default vazio)
    nats = optional(map(object({
      router_name                        = string
      region                             = string
      source_subnetwork_ip_ranges_to_nat = optional(string, "ALL_SUBNETWORKS_ALL_IP_RANGES")
    })), {})
  }))
  default = {}

  # Validação 1: Garante que o Cloud NAT aponte para um Cloud Router declarado na mesma VPC
  validation {
    condition = alltrue(flatten([
      for vpc_name, vpc in var.networks : [
        for nat_name, nat in vpc.nats :
        contains(keys(vpc.routers), nat.router_name)
      ]
    ]))
    error_message = "Erro de configuração: Todo Cloud NAT precisa referenciar um 'router_name' válido declarado na mesma VPC."
  }

  # Validação 2: Garante que o Cloud NAT esteja na mesma região do Cloud Router referenciado
  validation {
    condition = alltrue(flatten([
      for vpc_name, vpc in var.networks : [
        for nat_name, nat in vpc.nats :
        contains(keys(vpc.routers), nat.router_name) ? vpc.routers[nat.router_name].region == nat.region : true
      ]
    ]))
    error_message = "Erro de configuração: O Cloud NAT deve estar na mesma região ('region') do Cloud Router referenciado."
  }

  # Validação 3: Valida purpose e role das subnets (ex.: Proxy-Only Subnets para Regional/Internal Managed ALB)
  validation {
    condition = alltrue(flatten([
      for vpc_name, vpc in var.networks : [
        for sub_name, sub in vpc.subnets :
        contains(["PRIVATE", "REGIONAL_MANAGED_PROXY", "GLOBAL_MANAGED_PROXY", "PRIVATE_SERVICE_CONNECT", "PEER_MIGRATION"], sub.purpose) &&
        (contains(["REGIONAL_MANAGED_PROXY", "GLOBAL_MANAGED_PROXY"], sub.purpose) ? (sub.role != null && contains(["ACTIVE", "BACKUP"], sub.role) && sub.private_ip_google_access != true) : true)
      ]
    ]))
    error_message = "Erro de configuração: Subnets com purpose 'REGIONAL_MANAGED_PROXY' ou 'GLOBAL_MANAGED_PROXY' exigem 'role' ('ACTIVE' ou 'BACKUP') e não devem habilitar 'private_ip_google_access = true'."
  }
}
