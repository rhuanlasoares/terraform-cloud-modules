variable "default_tags" {
  description = "Tags padrão aplicadas a todos os recursos AWS que suportam tags"
  type        = map(string)
  default     = {}
}

variable "roles" {
  description = "Mapa contendo a configuração das IAM Roles na AWS, Trust Policy declarativa e Instance Profile opcional"
  type = map(object({
    name                    = optional(string)
    description             = optional(string, "IAM Role gerenciada via Terraform")
    path                    = optional(string, "/")
    max_session_duration    = optional(number, 3600)
    permissions_boundary    = optional(string, null)
    force_detach_policies   = optional(bool, false)
    create_instance_profile = optional(bool, false)
    tags                    = optional(map(string), {})

    # Trust Policy declarativa (pelo menos uma fonte deve ser configurada)
    trust = object({
      # Serviços AWS (ex.: ["ecs-tasks.amazonaws.com", "ec2.amazonaws.com"])
      services = optional(set(string), [])

      # Contas ou Roles AWS (Cross-Account / AssumeRole)
      aws_principals = optional(map(object({
        arns        = set(string)
        external_id = optional(string, null)
      })), {})

      # Provedores OIDC (ex.: GitHub Actions, EKS IRSA)
      oidc = optional(map(object({
        provider_arn = string
        audience     = optional(string, "sts.amazonaws.com")
        subjects     = set(string)
        claim_key    = optional(string, "sub")
        audience_key = optional(string, "aud")
      })), {})

      # Statements customizados para casos avançados (ex.: SAML ou condições específicas)
      custom_statements = optional(list(object({
        sid        = optional(string)
        effect     = optional(string, "Allow")
        actions    = set(string)
        principals = map(set(string))
        conditions = optional(map(object({
          test     = string
          variable = string
          values   = set(string)
        })), {})
      })), [])
    })
  }))
  default = {}

  # Validação 1: Nome da Role compatível com regras da AWS (1-64 caracteres permitidos)
  validation {
    condition = alltrue([
      for role_key, role in var.roles :
      can(regex("^[a-zA-Z0-9+=,.@_-]{1,64}$", coalesce(role.name, role_key)))
    ])
    error_message = "Erro de configuração: O nome da IAM Role ('name' ou chave do mapa) deve ter entre 1 e 64 caracteres contendo apenas letras, números e '+ = , . @ _ -'."
  }

  # Validação 2: max_session_duration entre 3600 (1h) e 43200 (12h)
  validation {
    condition = alltrue([
      for role_key, role in var.roles :
      role.max_session_duration >= 3600 && role.max_session_duration <= 43200
    ])
    error_message = "Erro de configuração: 'max_session_duration' deve estar entre 3600 (1 hora) e 43200 (12 horas) segundos."
  }

  # Validação 3: path deve começar e terminar com '/'
  validation {
    condition = alltrue([
      for role_key, role in var.roles :
      can(regex("^/$|^/.*/$", role.path))
    ])
    error_message = "Erro de configuração: 'path' deve começar e terminar com '/' (ex.: '/' ou '/service-roles/')."
  }

  # Validação 4: permissions_boundary deve ser um ARN válido de IAM Policy quando informado
  validation {
    condition = alltrue([
      for role_key, role in var.roles :
      role.permissions_boundary == null ? true : can(regex("^arn:aws[a-z-]*:iam::(\\d{12}|aws):policy/.+$", role.permissions_boundary))
    ])
    error_message = "Erro de configuração: 'permissions_boundary' deve ser um ARN válido de IAM Policy (ex.: 'arn:aws:iam::123456789012:policy/boundary')."
  }

  # Validação 5: Garante que toda Role tenha pelo menos uma fonte de confiança (trust) configurada
  validation {
    condition = alltrue([
      for role_key, role in var.roles :
      length(role.trust.services) > 0 ||
      length(role.trust.aws_principals) > 0 ||
      length(role.trust.oidc) > 0 ||
      length(role.trust.custom_statements) > 0
    ])
    error_message = "Erro de configuração: Toda IAM Role deve definir pelo menos uma origem em 'trust' ('services', 'aws_principals', 'oidc' ou 'custom_statements')."
  }

  # Validação 6: Garante ARN válido de OIDC provider e subjects não vazios
  validation {
    condition = alltrue(flatten([
      for role_key, role in var.roles : [
        for oidc_key, oidc in role.trust.oidc :
        can(regex("^arn:aws[a-z-]*:iam::\\d{12}:oidc-provider/.+$", oidc.provider_arn)) &&
        length(oidc.subjects) > 0
      ]
    ]))
    error_message = "Erro de configuração: Toda entrada em 'trust.oidc' deve informar um 'provider_arn' válido ('arn:aws:iam::<account>:oidc-provider/...') e ao menos um subject em 'subjects'."
  }

  # Validação 7: Garante ARNs não vazios em aws_principals e statements válidos em custom_statements
  validation {
    condition = alltrue(flatten([
      for role_key, role in var.roles : concat(
        [for p_key, p in role.trust.aws_principals : length(p.arns) > 0],
        [
          for st in role.trust.custom_statements :
          contains(["Allow", "Deny"], st.effect) &&
          length(st.actions) > 0 &&
          length(st.principals) > 0
        ]
      )
    ]))
    error_message = "Erro de configuração: 'trust.aws_principals.*.arns' não pode ser vazio e 'trust.custom_statements' deve ter 'effect' ('Allow' ou 'Deny'), 'actions' e 'principals' não vazios."
  }
}
