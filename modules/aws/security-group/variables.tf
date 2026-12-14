variable "default_tags" {
  description = "Tags padrão aplicadas a todos os recursos AWS que suportam tags"
  type        = map(string)
  default     = {}
}

variable "security_groups" {
  description = "Mapa contendo a configuração dos Security Groups na AWS e suas regras desacopladas de ingress e egress"
  type = map(object({
    name                   = optional(string)
    name_prefix            = optional(string)
    description            = optional(string, "Security Group gerenciado via Terraform")
    vpc_id                 = string
    region                 = optional(string, null)
    revoke_rules_on_delete = optional(bool, false)
    tags                   = optional(map(string), {})

    ingress_rules = optional(map(object({
      description                  = optional(string, "Regra de ingress gerenciada via Terraform")
      ip_protocol                  = string
      from_port                    = optional(number, null)
      to_port                      = optional(number, null)
      cidr_ipv4                    = optional(string, null)
      cidr_ipv6                    = optional(string, null)
      prefix_list_id               = optional(string, null)
      referenced_security_group_id = optional(string, null)
      referenced_sg_key            = optional(string, null)
      tags                         = optional(map(string), {})
    })), {})

    egress_rules = optional(map(object({
      description                  = optional(string, "Regra de egress gerenciada via Terraform")
      ip_protocol                  = string
      from_port                    = optional(number, null)
      to_port                      = optional(number, null)
      cidr_ipv4                    = optional(string, null)
      cidr_ipv6                    = optional(string, null)
      prefix_list_id               = optional(string, null)
      referenced_security_group_id = optional(string, null)
      referenced_sg_key            = optional(string, null)
      tags                         = optional(map(string), {})
    })), {})
  }))
  default = {}

  # Validação 1: Garante vpc_id não vazio, não coexistência de name/name_prefix e proibição do prefixo 'sg-'
  validation {
    condition = alltrue([
      for sg_key, sg in var.security_groups :
      trimspace(sg.vpc_id) != "" &&
      !(sg.name != null && sg.name_prefix != null) &&
      !startswith(lower(coalesce(sg.name, sg.name_prefix, sg_key)), "sg-")
    ])
    error_message = "Erro de configuração: Todo Security Group exige 'vpc_id' não vazio, não pode definir 'name' e 'name_prefix' simultaneamente e o nome não pode iniciar com 'sg-'."
  }

  # Validação 2: Garante que toda regra de ingress e egress defina exatamente uma origem/destino válida
  validation {
    condition = alltrue(flatten([
      for sg_key, sg in var.security_groups : [
        for rule_key, r in merge(sg.ingress_rules, sg.egress_rules) :
        length(compact([
          r.cidr_ipv4,
          r.cidr_ipv6,
          r.prefix_list_id,
          r.referenced_security_group_id,
          r.referenced_sg_key,
        ])) == 1
      ]
    ]))
    error_message = "Erro de configuração: Cada regra de ingress/egress deve definir exatamente um alvo entre 'cidr_ipv4', 'cidr_ipv6', 'prefix_list_id', 'referenced_security_group_id' ou 'referenced_sg_key'."
  }

  # Validação 3: Garante que referenced_sg_key aponte para um Security Group declarado no próprio mapa
  validation {
    condition = alltrue(flatten([
      for sg_key, sg in var.security_groups : [
        for rule_key, r in merge(sg.ingress_rules, sg.egress_rules) :
        r.referenced_sg_key == null ? true : contains(keys(var.security_groups), r.referenced_sg_key)
      ]
    ]))
    error_message = "Erro de configuração: 'referenced_sg_key' deve referenciar uma chave existente em 'var.security_groups'."
  }

  # Validação 4: Garante portas válidas para protocolos TCP/UDP e ausência de portas quando ip_protocol = -1
  validation {
    condition = alltrue(flatten([
      for sg_key, sg in var.security_groups : [
        for rule_key, r in merge(sg.ingress_rules, sg.egress_rules) :
        contains(["tcp", "udp"], lower(r.ip_protocol)) ? (
          r.from_port != null && r.to_port != null &&
          r.from_port >= 0 && r.to_port <= 65535 && r.from_port <= r.to_port
          ) : (
          lower(r.ip_protocol) == "-1" ? (r.from_port == null && r.to_port == null) : true
        )
      ]
    ]))
    error_message = "Erro de configuração: Regras 'tcp' ou 'udp' exigem 'from_port' e 'to_port' válidos (0-65535, from <= to); regras com ip_protocol = '-1' não devem definir portas."
  }
}
