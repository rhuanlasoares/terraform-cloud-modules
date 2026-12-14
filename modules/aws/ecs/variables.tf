variable "default_tags" {
  description = "Tags padrão aplicadas a todos os recursos AWS que suportam tags"
  type        = map(string)
  default     = {}
}

variable "clusters" {
  description = "Mapa contendo a configuração dos Clusters ECS (Capacity Providers, Container Insights e Namespace opcional para Service Connect)"
  type = map(object({
    name               = optional(string)
    region             = optional(string, null)
    container_insights = optional(string, "enhanced")
    capacity_providers = optional(set(string), ["FARGATE", "FARGATE_SPOT"])

    default_capacity_provider_strategy = optional(list(object({
      capacity_provider = string
      weight            = optional(number, 1)
      base              = optional(number, 0)
    })), [{ capacity_provider = "FARGATE", weight = 1, base = 0 }])

    service_connect_namespace = optional(object({
      name        = string
      description = optional(string, "Cloud Map HTTP Namespace para ECS Service Connect")
    }), null)

    tags = optional(map(string), {})
  }))
  default = {}

  # Validação 1: container_insights válido
  validation {
    condition = alltrue([
      for k, c in var.clusters :
      contains(["enhanced", "enabled", "disabled"], c.container_insights)
    ])
    error_message = "Erro de configuração: 'container_insights' deve ser 'enhanced', 'enabled' ou 'disabled'."
  }

  # Validação 2: default_capacity_provider_strategy referencia capacity_providers declarados
  validation {
    condition = alltrue(flatten([
      for k, c in var.clusters : [
        for s in c.default_capacity_provider_strategy :
        contains(c.capacity_providers, s.capacity_provider)
      ]
    ]))
    error_message = "Erro de configuração: Todo 'capacity_provider' em 'default_capacity_provider_strategy' deve estar presente em 'capacity_providers'."
  }
}

variable "services" {
  description = "Mapa contendo os serviços ECS conteinerizados com flag de exposição ('backend' interno vs 'frontend' interno exposto via ALB/Borda)"
  type = map(object({
    name                               = optional(string)
    region                             = optional(string, null)
    cluster_key                        = optional(string, null)
    cluster_arn                        = optional(string, null)
    exposure                           = string
    launch_type                        = optional(string, "FARGATE")
    desired_count                      = optional(number, 2)
    cpu                                = optional(number, 256)
    memory                             = optional(number, 512)
    execution_role_arn                 = string
    task_role_arn                      = optional(string, null)
    enable_execute_command             = optional(bool, false)
    force_new_deployment               = optional(bool, true)
    health_check_grace_period_seconds  = optional(number, 60)
    deployment_minimum_healthy_percent = optional(number, 100)
    deployment_maximum_percent         = optional(number, 200)

    runtime_platform = optional(object({
      cpu_architecture        = optional(string, "X86_64")
      operating_system_family = optional(string, "LINUX")
    }), {})

    deployment_circuit_breaker = optional(object({
      enable   = optional(bool, true)
      rollback = optional(bool, true)
    }), {})

    network = object({
      subnet_ids         = set(string)
      security_group_ids = set(string)
      assign_public_ip   = optional(bool, false)
    })

    containers = map(object({
      image                    = string
      essential                = optional(bool, true)
      cpu                      = optional(number, null)
      memory                   = optional(number, null)
      readonly_root_filesystem = optional(bool, false)
      command                  = optional(list(string), null)
      entrypoint               = optional(list(string), null)
      environment              = optional(map(string), {})
      secrets                  = optional(map(string), {})
      log_retention_in_days    = optional(number, 30)
      log_kms_key_id           = optional(string, null)

      port_mappings = optional(list(object({
        name           = string
        container_port = number
        host_port      = optional(number, null)
        protocol       = optional(string, "tcp")
        app_protocol   = optional(string, "http")
      })), [])

      health_check = optional(object({
        command      = list(string)
        interval     = optional(number, 30)
        timeout      = optional(number, 5)
        retries      = optional(number, 3)
        start_period = optional(number, 10)
      }), null)
    }))

    load_balancers = optional(list(object({
      target_group_arn = string
      container_name   = string
      container_port   = number
    })), [])

    service_connect = optional(object({
      enabled       = optional(bool, true)
      namespace_arn = optional(string, null)
      services = optional(list(object({
        port_name             = string
        discovery_name        = optional(string, null)
        client_alias_port     = number
        client_alias_dns_name = optional(string, null)
      })), [])
    }), null)

    autoscaling = optional(object({
      min_capacity        = number
      max_capacity        = number
      cpu_target_value    = optional(number, 70)
      memory_target_value = optional(number, null)
      scale_in_cooldown   = optional(number, 300)
      scale_out_cooldown  = optional(number, 60)
    }), null)

    tags = optional(map(string), {})
  }))
  default = {}

  # Validação 1: exposure deve ser estritamente 'backend' ou 'frontend'
  validation {
    condition = alltrue([
      for k, s in var.services :
      contains(["backend", "frontend"], s.exposure)
    ])
    error_message = "Erro de configuração: 'exposure' deve ser exatamente 'backend' ou 'frontend'."
  }

  # Validação 2: Containers ECS nunca recebem IP público direto (tanto backend quanto frontend ficam internos na VPC)
  validation {
    condition = alltrue([
      for k, s in var.services :
      s.network.assign_public_ip == false &&
      length(s.network.subnet_ids) > 0 &&
      length(s.network.security_group_ids) > 0
    ])
    error_message = "Erro de configuração: Por segurança, 'network.assign_public_ip' deve ser sempre 'false' (tanto para backend quanto para frontend) e 'subnet_ids'/'security_group_ids' devem ser não vazios."
  }

  # Validação 3: Serviços frontend exigem vinculação a ao menos um Target Group de Load Balancer
  validation {
    condition = alltrue([
      for k, s in var.services :
      s.exposure == "frontend" ? length(s.load_balancers) > 0 : true
    ])
    error_message = "Erro de configuração: Serviços com exposure = 'frontend' exigem ao menos uma entrada em 'load_balancers' para serem expostos com segurança via ALB/Borda."
  }

  # Validação 4: Exige cluster_key (existente em var.clusters) ou cluster_arn (mutualmente exclusivos)
  validation {
    condition = alltrue([
      for k, s in var.services :
      ((s.cluster_key != null) != (s.cluster_arn != null)) &&
      (s.cluster_key != null ? contains(keys(var.clusters), s.cluster_key) : true)
    ])
    error_message = "Erro de configuração: Todo serviço deve informar exclusivamente 'cluster_key' (existente em var.clusters) ou 'cluster_arn'."
  }

  # Validação 5: Containers não vazios, ao menos um essential, e load_balancers apontando para containers e portas válidos
  validation {
    condition = alltrue([
      for k, s in var.services :
      length(s.containers) > 0 &&
      anytrue([for ck, c in s.containers : c.essential]) &&
      alltrue([
        for lb in s.load_balancers :
        contains(keys(s.containers), lb.container_name) &&
        contains([for pm in s.containers[lb.container_name].port_mappings : pm.container_port], lb.container_port)
      ])
    ])
    error_message = "Erro de configuração: Todo serviço deve definir ao menos um container 'essential = true', e todo item em 'load_balancers' deve apontar para um 'container_name' e 'container_port' declarados em 'containers'."
  }

  # Validação 6: Service Connect deve referenciar port_name existente e possuir namespace resolvível
  validation {
    condition = alltrue([
      for k, s in var.services :
      s.service_connect == null ? true : (
        (
          s.service_connect.namespace_arn != null ||
          (s.cluster_key != null && try(var.clusters[s.cluster_key].service_connect_namespace != null, false))
        ) &&
        alltrue([
          for sc_svc in s.service_connect.services :
          contains(flatten([for ck, c in s.containers : [for pm in c.port_mappings : pm.name]]), sc_svc.port_name)
        ])
      )
    ])
    error_message = "Erro de configuração: 'service_connect' exige 'namespace_arn' (ou 'service_connect_namespace' no cluster) e 'port_name' existente em 'port_mappings'."
  }

  # Validação 7: CPU/Memória Fargate válidos e retenção de logs válida
  validation {
    condition = alltrue([
      for k, s in var.services :
      contains(["FARGATE", "EC2"], s.launch_type) &&
      (s.launch_type == "FARGATE" ? (contains([256, 512, 1024, 2048, 4096, 8192, 16384], s.cpu) && s.memory >= 512) : true) &&
      alltrue([
        for ck, c in s.containers :
        contains([0, 1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], c.log_retention_in_days)
      ])
    ])
    error_message = "Erro de configuração: 'launch_type' deve ser 'FARGATE' ou 'EC2', CPU Fargate deve ser válida (256..16384 com memória >= 512) e 'log_retention_in_days' deve seguir valores aceitos pelo CloudWatch Logs."
  }

  # Validação 8: Autoscaling consistente
  validation {
    condition = alltrue([
      for k, s in var.services :
      s.autoscaling == null ? true : (
        s.autoscaling.min_capacity >= 0 &&
        s.autoscaling.max_capacity >= s.autoscaling.min_capacity &&
        (s.autoscaling.cpu_target_value != null || s.autoscaling.memory_target_value != null)
      )
    ])
    error_message = "Erro de configuração: Em 'autoscaling', 'max_capacity' deve ser >= 'min_capacity' (>= 0) e pelo menos 'cpu_target_value' ou 'memory_target_value' deve ser definido."
  }
}
