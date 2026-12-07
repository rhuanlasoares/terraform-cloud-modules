variable "iam_bindings" {
  description = "Mapa centrado na identidade (Service Account, grupo, usuário ou Workload Identity) contendo permissões IAM aditivas em escopos gerais (projetos, pastas) e granulares (Artifact Registry, Secret Manager, Storage, Pub/Sub, Service Accounts)"
  type = map(object({
    member             = string
    default_project_id = optional(string)

    # Escopo Geral: Projetos (project_id herda a chave do mapa se omitido)
    projects = optional(map(object({
      project_id = optional(string)
      roles      = set(string)
      condition = optional(object({
        title       = string
        description = optional(string)
        expression  = string
      }), null)
    })), {})

    # Escopo Geral: Pastas (folder_id herda a chave do mapa se omitido)
    folders = optional(map(object({
      folder_id = optional(string)
      roles     = set(string)
      condition = optional(object({
        title       = string
        description = optional(string)
        expression  = string
      }), null)
    })), {})

    # Escopo Granular: Repositórios do Artifact Registry
    artifact_registry_repositories = optional(map(object({
      project_id = optional(string)
      location   = string
      repository = string
      roles      = set(string)
      condition = optional(object({
        title       = string
        description = optional(string)
        expression  = string
      }), null)
    })), {})

    # Escopo Granular: Secrets do Secret Manager
    secret_manager_secrets = optional(map(object({
      project_id = optional(string)
      secret_id  = string
      roles      = set(string)
      condition = optional(object({
        title       = string
        description = optional(string)
        expression  = string
      }), null)
    })), {})

    # Escopo Granular: Buckets do Cloud Storage
    storage_buckets = optional(map(object({
      bucket = string
      roles  = set(string)
      condition = optional(object({
        title       = string
        description = optional(string)
        expression  = string
      }), null)
    })), {})

    # Escopo Granular: Tópicos do Pub/Sub
    pubsub_topics = optional(map(object({
      project_id = optional(string)
      topic      = string
      roles      = set(string)
      condition = optional(object({
        title       = string
        description = optional(string)
        expression  = string
      }), null)
    })), {})

    # Escopo Granular: Subscriptions do Pub/Sub
    pubsub_subscriptions = optional(map(object({
      project_id   = optional(string)
      subscription = string
      roles        = set(string)
      condition = optional(object({
        title       = string
        description = optional(string)
        expression  = string
      }), null)
    })), {})

    # Escopo Granular: Service Accounts (ex.: impersonation cross-project)
    service_accounts = optional(map(object({
      service_account_id = string
      roles              = set(string)
      condition = optional(object({
        title       = string
        description = optional(string)
        expression  = string
      }), null)
    })), {})
  }))
  default = {}

  # Validação 1: Garante prefixo IAM válido do GCP em member
  validation {
    condition = alltrue([
      for binding_key, b in var.iam_bindings :
      can(regex("^(user:|serviceAccount:|group:|domain:|principal://|principalSet://|deleted:|allUsers$|allAuthenticatedUsers$)", b.member))
    ])
    error_message = "Erro de configuração: Todo 'member' em 'iam_bindings' deve usar um prefixo IAM válido do GCP (ex.: 'serviceAccount:', 'user:', 'group:', 'principalSet://')."
  }

  # Validação 2: Garante que todos os conjuntos de roles sejam não vazios e sigam o formato GCP
  validation {
    condition = alltrue(flatten([
      for binding_key, b in var.iam_bindings : concat(
        [for k, v in b.projects : length(v.roles) > 0 && alltrue([for r in v.roles : can(regex("^(roles/|projects/[^/]+/roles/|organizations/[^/]+/roles/).+", r))])],
        [for k, v in b.folders : length(v.roles) > 0 && alltrue([for r in v.roles : can(regex("^(roles/|projects/[^/]+/roles/|organizations/[^/]+/roles/).+", r))])],
        [for k, v in b.artifact_registry_repositories : length(v.roles) > 0 && alltrue([for r in v.roles : can(regex("^(roles/|projects/[^/]+/roles/|organizations/[^/]+/roles/).+", r))])],
        [for k, v in b.secret_manager_secrets : length(v.roles) > 0 && alltrue([for r in v.roles : can(regex("^(roles/|projects/[^/]+/roles/|organizations/[^/]+/roles/).+", r))])],
        [for k, v in b.storage_buckets : length(v.roles) > 0 && alltrue([for r in v.roles : can(regex("^(roles/|projects/[^/]+/roles/|organizations/[^/]+/roles/).+", r))])],
        [for k, v in b.pubsub_topics : length(v.roles) > 0 && alltrue([for r in v.roles : can(regex("^(roles/|projects/[^/]+/roles/|organizations/[^/]+/roles/).+", r))])],
        [for k, v in b.pubsub_subscriptions : length(v.roles) > 0 && alltrue([for r in v.roles : can(regex("^(roles/|projects/[^/]+/roles/|organizations/[^/]+/roles/).+", r))])],
        [for k, v in b.service_accounts : length(v.roles) > 0 && alltrue([for r in v.roles : can(regex("^(roles/|projects/[^/]+/roles/|organizations/[^/]+/roles/).+", r))])]
      )
    ]))
    error_message = "Erro de configuração: Todo bloco em 'iam_bindings' deve declarar ao menos uma role válida no formato 'roles/...', 'projects/<id>/roles/...' ou 'organizations/<id>/roles/...'."
  }

  # Validação 3: Garante project_id explícito ou default_project_id nos recursos granulares dependentes de projeto
  validation {
    condition = alltrue(flatten([
      for binding_key, b in var.iam_bindings : concat(
        [for k, v in b.artifact_registry_repositories : try(coalesce(v.project_id, b.default_project_id), "") != ""],
        [for k, v in b.secret_manager_secrets : try(coalesce(v.project_id, b.default_project_id), "") != ""],
        [for k, v in b.pubsub_topics : try(coalesce(v.project_id, b.default_project_id), "") != ""],
        [for k, v in b.pubsub_subscriptions : try(coalesce(v.project_id, b.default_project_id), "") != ""]
      )
    ]))
    error_message = "Erro de configuração: Recursos granulares de Artifact Registry, Secret Manager e Pub/Sub exigem 'project_id' no próprio recurso ou 'default_project_id' no bloco pai."
  }

  # Validação 4: Garante que condition tenha title e expression preenchidos quando informada
  validation {
    condition = alltrue(flatten([
      for binding_key, b in var.iam_bindings : concat(
        [for k, v in b.projects : v.condition == null ? true : (trimspace(v.condition.title) != "" && trimspace(v.condition.expression) != "")],
        [for k, v in b.folders : v.condition == null ? true : (trimspace(v.condition.title) != "" && trimspace(v.condition.expression) != "")],
        [for k, v in b.artifact_registry_repositories : v.condition == null ? true : (trimspace(v.condition.title) != "" && trimspace(v.condition.expression) != "")],
        [for k, v in b.secret_manager_secrets : v.condition == null ? true : (trimspace(v.condition.title) != "" && trimspace(v.condition.expression) != "")],
        [for k, v in b.storage_buckets : v.condition == null ? true : (trimspace(v.condition.title) != "" && trimspace(v.condition.expression) != "")],
        [for k, v in b.pubsub_topics : v.condition == null ? true : (trimspace(v.condition.title) != "" && trimspace(v.condition.expression) != "")],
        [for k, v in b.pubsub_subscriptions : v.condition == null ? true : (trimspace(v.condition.title) != "" && trimspace(v.condition.expression) != "")],
        [for k, v in b.service_accounts : v.condition == null ? true : (trimspace(v.condition.title) != "" && trimspace(v.condition.expression) != "")]
      )
    ]))
    error_message = "Erro de configuração: Quando 'condition' é informada, 'title' e 'expression' devem ser não vazios."
  }
}
