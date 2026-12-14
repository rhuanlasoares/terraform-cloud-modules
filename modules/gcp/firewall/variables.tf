variable "firewalls" {
  description = "Mapa contendo as regras de Cloud Firewall (VPC Firewall Rules) no GCP"
  type = map(object({
    project_id              = string
    network                 = string
    name                    = optional(string)
    description             = optional(string, "Regra de firewall gerenciada via Terraform")
    direction               = optional(string, "INGRESS")
    priority                = optional(number, 1000)
    disabled                = optional(bool, false)
    source_ranges           = optional(set(string), [])
    destination_ranges      = optional(set(string), [])
    source_tags             = optional(set(string), [])
    source_service_accounts = optional(set(string), [])
    target_tags             = optional(set(string), [])
    target_service_accounts = optional(set(string), [])
    log_metadata            = optional(string, null)

    allow = optional(list(object({
      protocol = string
      ports    = optional(list(string), [])
    })), [])

    deny = optional(list(object({
      protocol = string
      ports    = optional(list(string), [])
    })), [])
  }))
  default = {}

  # Validação 1: Nome RFC1035 válido para regras de firewall GCP
  validation {
    condition = alltrue([
      for fw_key, fw in var.firewalls :
      can(regex("^[a-z]([-a-z0-9]{0,61}[a-z0-9])?$", coalesce(fw.name, fw_key)))
    ])
    error_message = "Erro de configuração: O nome da regra ('name' ou chave do mapa) deve seguir o padrão RFC1035 do GCP (1-63 caracteres lowercase, dígitos e hífens, iniciando com letra)."
  }

  # Validação 2: Direction, priority e log_metadata válidos
  validation {
    condition = alltrue([
      for fw_key, fw in var.firewalls :
      contains(["INGRESS", "EGRESS"], fw.direction) &&
      fw.priority >= 0 && fw.priority <= 65535 &&
      (fw.log_metadata == null ? true : contains(["INCLUDE_ALL_METADATA", "EXCLUDE_ALL_METADATA"], fw.log_metadata))
    ])
    error_message = "Erro de configuração: 'direction' deve ser 'INGRESS' ou 'EGRESS', 'priority' entre 0 e 65535, e 'log_metadata' (quando definido) 'INCLUDE_ALL_METADATA' ou 'EXCLUDE_ALL_METADATA'."
  }

  # Validação 3: Deve definir exclusivamente allow ou deny (não vazios e não simultâneos)
  validation {
    condition = alltrue([
      for fw_key, fw in var.firewalls :
      (length(fw.allow) > 0 && length(fw.deny) == 0) ||
      (length(fw.deny) > 0 && length(fw.allow) == 0)
    ])
    error_message = "Erro de configuração: Toda regra de firewall deve definir blocos em 'allow' ou 'deny' (nunca ambos nem ambos vazios)."
  }

  # Validação 4: Coerência entre direction e origens/destinos e proibição de mistura tags/service_accounts
  validation {
    condition = alltrue([
      for fw_key, fw in var.firewalls : (
        fw.direction == "INGRESS" ? (
          length(fw.destination_ranges) == 0 &&
          (length(fw.source_ranges) > 0 || length(fw.source_tags) > 0 || length(fw.source_service_accounts) > 0)
          ) : (
          length(fw.source_ranges) == 0 &&
          length(fw.source_tags) == 0 &&
          length(fw.source_service_accounts) == 0 &&
          length(fw.destination_ranges) > 0
        )
      ) &&
      !(length(fw.source_tags) > 0 && length(fw.source_service_accounts) > 0) &&
      !(length(fw.target_tags) > 0 && length(fw.target_service_accounts) > 0)
    ])
    error_message = "Erro de configuração: Regras INGRESS exigem 'source_ranges'/'source_tags'/'source_service_accounts' (sem 'destination_ranges'); regras EGRESS exigem 'destination_ranges' (sem origens); e GCP não permite combinar tags e service_accounts no mesmo sentido."
  }
}
