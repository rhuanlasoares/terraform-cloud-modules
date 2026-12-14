variable "default_tags" {
  description = "Tags padrão aplicadas a todos os recursos AWS que suportam tags"
  type        = map(string)
  default     = {}
}

variable "certificates" {
  description = "Mapa contendo a configuração dos certificados ACM na AWS (incluindo suporte a region inline para us-east-1 no CloudFront e validação DNS opcional via Route53)"
  type = map(object({
    domain_name               = string
    subject_alternative_names = optional(set(string), [])
    validation_method         = optional(string, "DNS")
    key_algorithm             = optional(string, "RSA_2048")
    region                    = optional(string, null)
    route53_zone_id           = optional(string, null)
    validate_certificate      = optional(bool, true)
    validation_record_ttl     = optional(number, 60)
    tags                      = optional(map(string), {})
  }))
  default = {}

  # Validação 1: Garante domain_name não vazio e método de validação válido
  validation {
    condition = alltrue([
      for k, c in var.certificates :
      trimspace(c.domain_name) != "" &&
      contains(["DNS", "EMAIL"], c.validation_method) &&
      contains(["RSA_2048", "EC_prime256v1", "EC_secp384r1"], c.key_algorithm)
    ])
    error_message = "Erro de configuração: Todo certificado exige 'domain_name' não vazio, 'validation_method' ('DNS' ou 'EMAIL') e 'key_algorithm' válido ('RSA_2048', 'EC_prime256v1', 'EC_secp384r1')."
  }

  # Validação 2: validate_certificate com Route53 exige validation_method = DNS
  validation {
    condition = alltrue([
      for k, c in var.certificates :
      c.route53_zone_id != null ? c.validation_method == "DNS" : true
    ])
    error_message = "Erro de configuração: 'route53_zone_id' só pode ser usado quando 'validation_method = \"DNS\"'."
  }
}
