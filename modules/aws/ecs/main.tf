# 1. Namespaces HTTP do Cloud Map para ECS Service Connect (Opcional por cluster)
resource "aws_service_discovery_http_namespace" "this" {
  for_each = local.cluster_namespaces

  name        = each.value.name
  description = each.value.description
  region      = each.value.region
  tags        = each.value.tags
}

# 2. Clusters ECS
resource "aws_ecs_cluster" "this" {
  for_each = local.clusters

  name   = each.value.name
  region = each.value.region
  tags   = each.value.tags

  setting {
    name  = "containerInsights"
    value = each.value.container_insights
  }

  dynamic "service_connect_defaults" {
    for_each = each.value.service_connect_namespace != null ? [each.key] : []
    content {
      namespace = aws_service_discovery_http_namespace.this[service_connect_defaults.value].arn
    }
  }
}

# 3. Capacity Providers do Cluster ECS
resource "aws_ecs_cluster_capacity_providers" "this" {
  for_each = local.clusters

  cluster_name       = aws_ecs_cluster.this[each.key].name
  region             = each.value.region
  capacity_providers = tolist(each.value.capacity_providers)

  dynamic "default_capacity_provider_strategy" {
    for_each = each.value.default_capacity_provider_strategy
    content {
      capacity_provider = default_capacity_provider_strategy.value.capacity_provider
      weight            = default_capacity_provider_strategy.value.weight
      base              = default_capacity_provider_strategy.value.base
    }
  }
}

# 4. CloudWatch Log Groups por container
resource "aws_cloudwatch_log_group" "this" {
  for_each = local.log_groups

  name              = each.value.name
  region            = each.value.region
  retention_in_days = each.value.retention_in_days
  kms_key_id        = each.value.kms_key_id
  tags              = each.value.tags
}

# 5. Task Definitions
resource "aws_ecs_task_definition" "this" {
  for_each = local.services

  family                   = each.value.name
  region                   = each.value.region
  requires_compatibilities = [each.value.launch_type]
  network_mode             = "awsvpc"
  cpu                      = tostring(each.value.cpu)
  memory                   = tostring(each.value.memory)
  execution_role_arn       = each.value.execution_role_arn
  task_role_arn            = each.value.task_role_arn
  tags                     = each.value.tags

  runtime_platform {
    cpu_architecture        = each.value.runtime_platform.cpu_architecture
    operating_system_family = each.value.runtime_platform.operating_system_family
  }

  container_definitions = jsonencode([
    for c_key, c in each.value.containers : merge(
      {
        name                   = c_key
        image                  = c.image
        essential              = c.essential
        readonlyRootFilesystem = c.readonly_root_filesystem
        portMappings = [
          for pm in c.port_mappings : merge(
            {
              name          = pm.name
              containerPort = pm.container_port
              hostPort      = coalesce(pm.host_port, pm.container_port)
              protocol      = pm.protocol
            },
            pm.app_protocol != null ? { appProtocol = pm.app_protocol } : {}
          )
        ]
        environment = [
          for ek, ev in c.environment : {
            name  = ek
            value = ev
          }
        ]
        secrets = [
          for sk, sv in c.secrets : {
            name      = sk
            valueFrom = sv
          }
        ]
        logConfiguration = {
          logDriver = "awslogs"
          options = {
            "awslogs-group"         = aws_cloudwatch_log_group.this["${each.key}|${c_key}"].name
            "awslogs-region"        = each.value.effective_region
            "awslogs-stream-prefix" = c_key
          }
        }
      },
      c.cpu != null ? { cpu = c.cpu } : {},
      c.memory != null ? { memory = c.memory } : {},
      c.command != null ? { command = c.command } : {},
      c.entrypoint != null ? { entryPoint = c.entrypoint } : {},
      c.health_check != null ? {
        healthCheck = {
          command     = c.health_check.command
          interval    = c.health_check.interval
          timeout     = c.health_check.timeout
          retries     = c.health_check.retries
          startPeriod = c.health_check.start_period
        }
      } : {}
    )
  ])
}

# 6. ECS Services (containers mantidos estritamente internos na VPC)
resource "aws_ecs_service" "this" {
  for_each = local.services

  name                               = each.value.name
  region                             = each.value.region
  cluster                            = each.value.cluster_key != null ? aws_ecs_cluster.this[each.value.cluster_key].id : each.value.cluster_arn
  task_definition                    = aws_ecs_task_definition.this[each.key].arn
  desired_count                      = each.value.desired_count
  launch_type                        = each.value.launch_type
  enable_execute_command             = each.value.enable_execute_command
  force_new_deployment               = each.value.force_new_deployment
  health_check_grace_period_seconds  = length(each.value.load_balancers) > 0 ? each.value.health_check_grace_period_seconds : null
  deployment_minimum_healthy_percent = each.value.deployment_minimum_healthy_percent
  deployment_maximum_percent         = each.value.deployment_maximum_percent
  tags                               = each.value.tags

  deployment_circuit_breaker {
    enable   = each.value.deployment_circuit_breaker.enable
    rollback = each.value.deployment_circuit_breaker.rollback
  }

  network_configuration {
    subnets          = tolist(each.value.network.subnet_ids)
    security_groups  = tolist(each.value.network.security_group_ids)
    assign_public_ip = each.value.network.assign_public_ip
  }

  dynamic "load_balancer" {
    for_each = each.value.load_balancers
    content {
      target_group_arn = load_balancer.value.target_group_arn
      container_name   = load_balancer.value.container_name
      container_port   = load_balancer.value.container_port
    }
  }

  dynamic "service_connect_configuration" {
    for_each = each.value.service_connect != null ? [each.value.service_connect] : []
    content {
      enabled = service_connect_configuration.value.enabled
      namespace = coalesce(
        service_connect_configuration.value.namespace_arn,
        try(aws_service_discovery_http_namespace.this[each.value.cluster_key].arn, null)
      )

      dynamic "service" {
        for_each = service_connect_configuration.value.services
        content {
          port_name      = service.value.port_name
          discovery_name = service.value.discovery_name
          client_alias {
            port     = service.value.client_alias_port
            dns_name = service.value.client_alias_dns_name
          }
        }
      }
    }
  }
}

# 7. Application Auto Scaling (Opcional)
resource "aws_appautoscaling_target" "this" {
  for_each = local.autoscaling_targets

  service_namespace  = "ecs"
  scalable_dimension = "ecs:service:DesiredCount"
  resource_id        = each.value.resource_id
  region             = each.value.region
  min_capacity       = each.value.min_capacity
  max_capacity       = each.value.max_capacity

  depends_on = [aws_ecs_service.this]
}

resource "aws_appautoscaling_policy" "cpu" {
  for_each = local.autoscaling_cpu_policies

  name               = "${each.key}-cpu-target-tracking"
  policy_type        = "TargetTrackingScaling"
  region             = each.value.region
  resource_id        = aws_appautoscaling_target.this[each.key].resource_id
  scalable_dimension = aws_appautoscaling_target.this[each.key].scalable_dimension
  service_namespace  = aws_appautoscaling_target.this[each.key].service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }
    target_value       = each.value.target_value
    scale_in_cooldown  = each.value.scale_in_cooldown
    scale_out_cooldown = each.value.scale_out_cooldown
  }
}

resource "aws_appautoscaling_policy" "memory" {
  for_each = local.autoscaling_memory_policies

  name               = "${each.key}-memory-target-tracking"
  policy_type        = "TargetTrackingScaling"
  region             = each.value.region
  resource_id        = aws_appautoscaling_target.this[each.key].resource_id
  scalable_dimension = aws_appautoscaling_target.this[each.key].scalable_dimension
  service_namespace  = aws_appautoscaling_target.this[each.key].service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageMemoryUtilization"
    }
    target_value       = each.value.target_value
    scale_in_cooldown  = each.value.scale_in_cooldown
    scale_out_cooldown = each.value.scale_out_cooldown
  }
}
