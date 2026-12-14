variable "default_labels" {
  description = "Labels padrão aplicadas a todos os recursos GCP que suportam labels"
  type        = map(string)
  default     = {}
}

variable "services" {
  description = "Mapa contendo a configuração dos serviços Cloud Run v2 no GCP com flag de exposição ('backend' interno vs 'frontend' interno exposto via Load Balancer)"
  type = map(object({
    project_id                       = string
    location                         = string
    name                             = optional(string)
    description                      = optional(string, "Serviço Cloud Run gerenciado via Terraform")
    exposure                         = string
    ingress                          = optional(string, null)
    default_uri_disabled             = optional(bool, null)
    invoker_iam_disabled             = optional(bool, null)
    deletion_protection              = optional(bool, true)
    service_account                  = string
    execution_environment            = optional(string, "EXECUTION_ENVIRONMENT_GEN2")
    timeout                          = optional(string, "300s")
    max_instance_request_concurrency = optional(number, 80)
    labels                           = optional(map(string), {})

    scaling = optional(object({
      min_instance_count = optional(number, 0)
      max_instance_count = optional(number, 10)
    }), {})

    vpc_access = optional(object({
      network    = optional(string, null)
      subnetwork = optional(string, null)
      tags       = optional(list(string), [])
      connector  = optional(string, null)
      egress     = optional(string, "PRIVATE_RANGES_ONLY")
    }), null)

    containers = map(object({
      image             = string
      port              = optional(number, 8080)
      cpu               = optional(string, "1000m")
      memory            = optional(string, "512Mi")
      cpu_idle          = optional(bool, true)
      startup_cpu_boost = optional(bool, true)
      command           = optional(list(string), null)
      args              = optional(list(string), null)
      env               = optional(map(string), {})

      secret_env = optional(map(object({
        secret  = string
        version = optional(string, "latest")
      })), {})

      startup_probe = optional(object({
        path                  = optional(string, "/health")
        port                  = optional(number, null)
        initial_delay_seconds = optional(number, 0)
        timeout_seconds       = optional(number, 3)
        period_seconds        = optional(number, 10)
        failure_threshold     = optional(number, 3)
      }), null)

      liveness_probe = optional(object({
        path                  = optional(string, "/health")
        port                  = optional(number, null)
        initial_delay_seconds = optional(number, 10)
        timeout_seconds       = optional(number, 3)
        period_seconds        = optional(number, 30)
        failure_threshold     = optional(number, 3)
      }), null)
    }))

    iam_invokers = optional(map(object({
      member = string
      roles  = optional(set(string), ["roles/run.invoker"])
      condition = optional(object({
        title       = string
        description = optional(string)
        expression  = string
      }), null)
    })), {})
  }))
  default = {}

  # Validação 1: Nome do serviço compatível com Cloud Run (RFC 1035 lowercase até 49 caracteres)
  validation {
    condition = alltrue([
      for k, s in var.services :
      can(regex("^[a-z]([-a-z0-9]{0,47}[a-z0-9])?$", coalesce(s.name, k)))
    ])
    error_message = "Erro de configuração: O nome do serviço Cloud Run ('name' ou chave do mapa) deve ter 1-49 caracteres lowercase, iniciar com letra e terminar com letra/dígito."
  }

  # Validação 2: exposure estritamente 'backend' ou 'frontend'
  validation {
    condition = alltrue([
      for k, s in var.services :
      contains(["backend", "frontend"], s.exposure)
    ])
    error_message = "Erro de configuração: 'exposure' deve ser exatamente 'backend' ou 'frontend'."
  }

  # Validação 3: Bloqueia exposição pública direta (INGRESS_TRAFFIC_ALL) e restringe ingress conforme exposure
  validation {
    condition = alltrue([
      for k, s in var.services : (
        s.exposure == "backend"
        ? contains(["INGRESS_TRAFFIC_INTERNAL_ONLY", "INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER"], coalesce(s.ingress, "INGRESS_TRAFFIC_INTERNAL_ONLY"))
        : coalesce(s.ingress, "INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER") == "INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER"
      )
    ])
    error_message = "Erro de configuração: 'INGRESS_TRAFFIC_ALL' é proibido. Backends aceitam apenas 'INGRESS_TRAFFIC_INTERNAL_ONLY' ou 'INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER'; frontends exigem 'INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER'."
  }

  # Validação 4: Zero Trust obrigatório para backend (sem invoker_iam_disabled e sem allUsers/allAuthenticatedUsers)
  validation {
    condition = alltrue([
      for k, s in var.services :
      s.exposure == "backend" ? (
        coalesce(s.invoker_iam_disabled, false) == false &&
        alltrue([
          for ik, inv in s.iam_invokers :
          !contains(["allUsers", "allAuthenticatedUsers"], inv.member)
        ])
      ) : true
    ])
    error_message = "Erro de configuração: Serviços com exposure = 'backend' não podem definir 'invoker_iam_disabled = true' nem conceder acesso a 'allUsers' ou 'allAuthenticatedUsers'."
  }

  # Validação 5: Containers não vazios, execution_environment válido e limites de scaling coerentes
  validation {
    condition = alltrue([
      for k, s in var.services :
      length(s.containers) > 0 &&
      contains(["EXECUTION_ENVIRONMENT_GEN1", "EXECUTION_ENVIRONMENT_GEN2"], s.execution_environment) &&
      s.scaling.min_instance_count >= 0 &&
      s.scaling.max_instance_count >= s.scaling.min_instance_count &&
      alltrue([
        for ck, c in s.containers :
        (c.startup_probe == null ? true : try(coalesce(c.startup_probe.port, c.port), 0) > 0) &&
        (c.liveness_probe == null ? true : try(coalesce(c.liveness_probe.port, c.port), 0) > 0)
      ])
    ])
    error_message = "Erro de configuração: Todo serviço deve declarar ao menos um container, usar 'EXECUTION_ENVIRONMENT_GEN1'/'GEN2', ter 'scaling.max_instance_count >= min_instance_count >= 0' e probes com porta válida."
  }

  # Validação 6: vpc_access não mistura Direct VPC Egress (network/subnetwork) com connector legado
  validation {
    condition = alltrue([
      for k, s in var.services :
      s.vpc_access == null ? true : (
        contains(["PRIVATE_RANGES_ONLY", "ALL_TRAFFIC"], s.vpc_access.egress) &&
        !(s.vpc_access.connector != null && (s.vpc_access.network != null || s.vpc_access.subnetwork != null)) &&
        (
          s.vpc_access.connector != null ||
          (s.vpc_access.network != null && s.vpc_access.subnetwork != null)
        )
      )
    ])
    error_message = "Erro de configuração: Em 'vpc_access', informe 'network' + 'subnetwork' (Direct VPC Egress) OU 'connector' (nunca ambos) e 'egress' igual a 'PRIVATE_RANGES_ONLY' ou 'ALL_TRAFFIC'."
  }

  # Validação 7: iam_invokers com prefixo IAM, roles e conditions válidos
  validation {
    condition = alltrue(flatten([
      for k, s in var.services : [
        for ik, inv in s.iam_invokers :
        can(regex("^(user:|serviceAccount:|group:|domain:|principal://|principalSet://|deleted:|allUsers$|allAuthenticatedUsers$)", inv.member)) &&
        length(inv.roles) > 0 &&
        alltrue([for r in inv.roles : can(regex("^(roles/|projects/[^/]+/roles/|organizations/[^/]+/roles/).+", r))]) &&
        (inv.condition == null ? true : (trimspace(inv.condition.title) != "" && trimspace(inv.condition.expression) != ""))
      ]
    ]))
    error_message = "Erro de configuração: Todo item em 'iam_invokers' exige 'member' com prefixo IAM válido do GCP, 'roles' válidas e não vazias e 'condition' com 'title'/'expression' preenchidos quando informada."
  }
}
