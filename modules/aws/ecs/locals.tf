data "aws_region" "current" {}

locals {
  clusters = {
    for k, c in var.clusters : k => {
      name                               = coalesce(c.name, k)
      region                             = c.region
      container_insights                 = c.container_insights
      capacity_providers                 = c.capacity_providers
      default_capacity_provider_strategy = c.default_capacity_provider_strategy
      service_connect_namespace          = c.service_connect_namespace
      tags = merge(var.default_tags, c.tags, {
        Name = coalesce(c.name, k)
      })
    }
  }

  cluster_namespaces = {
    for k, c in local.clusters : k => {
      name        = c.service_connect_namespace.name
      description = c.service_connect_namespace.description
      region      = c.region
      tags = merge(c.tags, {
        Name = c.service_connect_namespace.name
      })
    } if c.service_connect_namespace != null
  }

  services = {
    for k, s in var.services : k => {
      name                               = coalesce(s.name, k)
      region                             = s.region
      effective_region                   = coalesce(s.region, data.aws_region.current.region)
      cluster_key                        = s.cluster_key
      cluster_arn                        = s.cluster_arn
      cluster_name_for_asg               = s.cluster_key != null ? local.clusters[s.cluster_key].name : element(split("/", s.cluster_arn), length(split("/", s.cluster_arn)) - 1)
      exposure                           = s.exposure
      launch_type                        = s.launch_type
      desired_count                      = s.desired_count
      cpu                                = s.cpu
      memory                             = s.memory
      execution_role_arn                 = s.execution_role_arn
      task_role_arn                      = s.task_role_arn
      enable_execute_command             = s.enable_execute_command
      force_new_deployment               = s.force_new_deployment
      health_check_grace_period_seconds  = s.health_check_grace_period_seconds
      deployment_minimum_healthy_percent = s.deployment_minimum_healthy_percent
      deployment_maximum_percent         = s.deployment_maximum_percent
      runtime_platform                   = s.runtime_platform
      deployment_circuit_breaker         = s.deployment_circuit_breaker
      network                            = s.network
      containers                         = s.containers
      load_balancers                     = s.load_balancers
      service_connect                    = s.service_connect
      autoscaling                        = s.autoscaling
      tags = merge(var.default_tags, s.tags, {
        Name     = coalesce(s.name, k)
        Exposure = s.exposure
      })
    }
  }

  log_groups = merge([
    for svc_key, svc in local.services : {
      for c_key, c in svc.containers :
      "${svc_key}|${c_key}" => {
        svc_key           = svc_key
        container_key     = c_key
        name              = "/aws/ecs/${svc.name}/${c_key}"
        region            = svc.region
        retention_in_days = c.log_retention_in_days
        kms_key_id        = c.log_kms_key_id
        tags = merge(svc.tags, {
          Name = "/aws/ecs/${svc.name}/${c_key}"
        })
      }
    }
  ]...)

  autoscaling_targets = {
    for k, s in local.services : k => {
      svc_key      = k
      region       = s.region
      min_capacity = s.autoscaling.min_capacity
      max_capacity = s.autoscaling.max_capacity
      resource_id  = "service/${s.cluster_name_for_asg}/${s.name}"
    } if s.autoscaling != null
  }

  autoscaling_cpu_policies = {
    for k, s in local.services : k => {
      region             = s.region
      target_value       = s.autoscaling.cpu_target_value
      scale_in_cooldown  = s.autoscaling.scale_in_cooldown
      scale_out_cooldown = s.autoscaling.scale_out_cooldown
    } if s.autoscaling != null && s.autoscaling.cpu_target_value != null
  }

  autoscaling_memory_policies = {
    for k, s in local.services : k => {
      region             = s.region
      target_value       = s.autoscaling.memory_target_value
      scale_in_cooldown  = s.autoscaling.scale_in_cooldown
      scale_out_cooldown = s.autoscaling.scale_out_cooldown
    } if s.autoscaling != null && s.autoscaling.memory_target_value != null
  }
}
