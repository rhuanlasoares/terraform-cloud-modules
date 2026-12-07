variable "service_accounts" {
  description = "Mapa contendo a configuração das Service Accounts GCP e suas permissões opcionais sobre a própria SA (Impersonation / Workload Identity)"
  type = map(object({
    project_id                   = string
    account_id                   = optional(string)
    display_name                 = optional(string)
    description                  = optional(string, "Service Account gerenciada via Terraform")
    disabled                     = optional(bool, false)
    create_ignore_already_exists = optional(bool, false)

    # Permissões sobre a própria SA (ex.: Workload Identity User, Token Creator, Service Account User)
    iam_members = optional(map(object({
      member = string
      roles  = set(string)
      condition = optional(object({
        title       = string
        description = optional(string)
        expression  = string
      }), null)
    })), {})
  }))
  default = {}

  # Validação 1: Garante que o account_id siga as regras oficiais do GCP (6-30 caracteres, lowercase, dígitos e hífens)
  validation {
    condition = alltrue([
      for sa_key, sa in var.service_accounts :
      can(regex("^[a-z][-a-z0-9]{4,28}[a-z0-9]$", coalesce(sa.account_id, sa_key)))
    ])
    error_message = "Erro de configuração: O 'account_id' (ou a chave do mapa) deve ter entre 6 e 30 caracteres, iniciar com letra minúscula, terminar com letra minúscula ou número e conter apenas letras minúsculas, números e hífens."
  }

  # Validação 2: Garante limites de tamanho do display_name (<= 100) e description (<= 256)
  validation {
    condition = alltrue([
      for sa_key, sa in var.service_accounts :
      (sa.display_name == null ? true : length(sa.display_name) <= 100) &&
      (sa.description == null ? true : length(sa.description) <= 256)
    ])
    error_message = "Erro de configuração: 'display_name' deve ter no máximo 100 caracteres e 'description' no máximo 256 caracteres."
  }

  # Validação 3: Garante formato válido para member em iam_members
  validation {
    condition = alltrue(flatten([
      for sa_key, sa in var.service_accounts : [
        for iam_key, iam in sa.iam_members :
        can(regex("^(user:|serviceAccount:|group:|domain:|principal://|principalSet://|deleted:|allUsers$|allAuthenticatedUsers$)", iam.member))
      ]
    ]))
    error_message = "Erro de configuração: Todo 'member' em 'iam_members' deve usar um prefixo IAM válido do GCP (ex.: 'serviceAccount:', 'user:', 'group:', 'principalSet://')."
  }

  # Validação 4: Garante que roles não seja vazio e siga formato válido de role GCP
  validation {
    condition = alltrue(flatten([
      for sa_key, sa in var.service_accounts : [
        for iam_key, iam in sa.iam_members :
        length(iam.roles) > 0 && alltrue([
          for role in iam.roles :
          can(regex("^(roles/|projects/[^/]+/roles/|organizations/[^/]+/roles/).+", role))
        ])
      ]
    ]))
    error_message = "Erro de configuração: 'roles' em 'iam_members' não pode ser vazio e deve seguir o formato 'roles/...', 'projects/<id>/roles/...' ou 'organizations/<id>/roles/...'."
  }

  # Validação 5: Garante que condition tenha title e expression preenchidos quando informada
  validation {
    condition = alltrue(flatten([
      for sa_key, sa in var.service_accounts : [
        for iam_key, iam in sa.iam_members :
        iam.condition == null ? true : (trimspace(iam.condition.title) != "" && trimspace(iam.condition.expression) != "")
      ]
    ]))
    error_message = "Erro de configuração: Quando 'condition' é informada em 'iam_members', 'title' e 'expression' devem ser não vazios."
  }
}
