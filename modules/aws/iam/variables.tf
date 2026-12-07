variable "default_tags" {
  description = "Tags padrão aplicadas a todos os recursos AWS que suportam tags"
  type        = map(string)
  default     = {}
}

variable "policies" {
  description = "Mapa de Customer Managed Policies reutilizáveis (gerais ou granulares por ARN)"
  type = map(object({
    name        = optional(string)
    description = optional(string, "IAM Policy gerenciada via Terraform")
    path        = optional(string, "/")
    tags        = optional(map(string), {})

    statements = map(object({
      effect    = optional(string, "Allow")
      actions   = set(string)
      resources = set(string)
      conditions = optional(map(object({
        test     = string
        variable = string
        values   = set(string)
      })), {})
    }))
  }))
  default = {}

  # Validação 1: Nome da policy válido pela AWS (1-128 caracteres permitidos)
  validation {
    condition = alltrue([
      for policy_key, p in var.policies :
      can(regex("^[a-zA-Z0-9+=,.@_-]{1,128}$", coalesce(p.name, policy_key)))
    ])
    error_message = "Erro de configuração: O nome da IAM Policy ('name' ou chave do mapa) deve ter entre 1 e 128 caracteres contendo apenas letras, números e '+ = , . @ _ -'."
  }

  # Validação 2: path deve começar e terminar com '/'
  validation {
    condition = alltrue([
      for policy_key, p in var.policies :
      can(regex("^/$|^/.*/$", p.path))
    ])
    error_message = "Erro de configuração: 'path' em 'policies' deve começar e terminar com '/'."
  }

  # Validação 3: statements não vazio com effect, actions, resources e conditions válidos
  validation {
    condition = alltrue([
      for policy_key, p in var.policies :
      length(p.statements) > 0 && alltrue([
        for st_key, st in p.statements :
        contains(["Allow", "Deny"], st.effect) &&
        length(st.actions) > 0 &&
        length(st.resources) > 0 &&
        alltrue([
          for c_key, c in st.conditions :
          trimspace(c.test) != "" && trimspace(c.variable) != "" && length(c.values) > 0
        ])
      ])
    ])
    error_message = "Erro de configuração: Toda policy em 'policies' deve declarar ao menos um statement com 'effect' ('Allow' ou 'Deny'), 'actions' e 'resources' não vazios e 'conditions' válidas."
  }
}

variable "role_bindings" {
  description = "Mapa centrado na Role contendo AWS Managed Policies, Customer Managed Policies (de var.policies) e Inline Policies granulares"
  type = map(object({
    role_name           = string
    managed_policy_arns = optional(set(string), [])
    policy_names        = optional(set(string), [])

    inline_policies = optional(map(object({
      statements = map(object({
        effect    = optional(string, "Allow")
        actions   = set(string)
        resources = set(string)
        conditions = optional(map(object({
          test     = string
          variable = string
          values   = set(string)
        })), {})
      }))
    })), {})
  }))
  default = {}

  # Validação 1: ARNs válidos em managed_policy_arns
  validation {
    condition = alltrue(flatten([
      for binding_key, b in var.role_bindings : [
        for arn in b.managed_policy_arns :
        can(regex("^arn:aws[a-z-]*:iam::(\\d{12}|aws):policy/.+$", arn))
      ]
    ]))
    error_message = "Erro de configuração: Todo item em 'role_bindings.*.managed_policy_arns' deve ser um ARN válido de IAM Policy."
  }

  # Validação 2: inline_policies com statements válidos e não vazios
  validation {
    condition = alltrue(flatten([
      for binding_key, b in var.role_bindings : [
        for pol_key, pol in b.inline_policies :
        length(pol.statements) > 0 && alltrue([
          for st_key, st in pol.statements :
          contains(["Allow", "Deny"], st.effect) &&
          length(st.actions) > 0 &&
          length(st.resources) > 0 &&
          alltrue([
            for c_key, c in st.conditions :
            trimspace(c.test) != "" && trimspace(c.variable) != "" && length(c.values) > 0
          ])
        ])
      ]
    ]))
    error_message = "Erro de configuração: Toda 'inline_policies' em 'role_bindings' deve conter ao menos um statement válido ('effect', 'actions', 'resources' e 'conditions')."
  }
}

variable "group_bindings" {
  description = "Mapa centrado no IAM Group contendo AWS Managed Policies, Customer Managed Policies (de var.policies) e Inline Policies granulares"
  type = map(object({
    group_name          = string
    managed_policy_arns = optional(set(string), [])
    policy_names        = optional(set(string), [])

    inline_policies = optional(map(object({
      statements = map(object({
        effect    = optional(string, "Allow")
        actions   = set(string)
        resources = set(string)
        conditions = optional(map(object({
          test     = string
          variable = string
          values   = set(string)
        })), {})
      }))
    })), {})
  }))
  default = {}

  # Validação 1: ARNs válidos em managed_policy_arns
  validation {
    condition = alltrue(flatten([
      for binding_key, b in var.group_bindings : [
        for arn in b.managed_policy_arns :
        can(regex("^arn:aws[a-z-]*:iam::(\\d{12}|aws):policy/.+$", arn))
      ]
    ]))
    error_message = "Erro de configuração: Todo item em 'group_bindings.*.managed_policy_arns' deve ser um ARN válido de IAM Policy."
  }

  # Validação 2: inline_policies com statements válidos e não vazios
  validation {
    condition = alltrue(flatten([
      for binding_key, b in var.group_bindings : [
        for pol_key, pol in b.inline_policies :
        length(pol.statements) > 0 && alltrue([
          for st_key, st in pol.statements :
          contains(["Allow", "Deny"], st.effect) &&
          length(st.actions) > 0 &&
          length(st.resources) > 0 &&
          alltrue([
            for c_key, c in st.conditions :
            trimspace(c.test) != "" && trimspace(c.variable) != "" && length(c.values) > 0
          ])
        ])
      ]
    ]))
    error_message = "Erro de configuração: Toda 'inline_policies' em 'group_bindings' deve conter ao menos um statement válido ('effect', 'actions', 'resources' e 'conditions')."
  }
}
