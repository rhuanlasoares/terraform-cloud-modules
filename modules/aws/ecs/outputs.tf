output "clusters" {
  description = "Mapa completo com metadados de cada Cluster ECS criado"
  value = {
    for k, v in aws_ecs_cluster.this : k => {
      id   = v.id
      arn  = v.arn
      name = v.name
    }
  }
}

output "service_connect_namespace_arns" {
  description = "Mapa com os ARNs dos namespaces Cloud Map criados por cluster"
  value       = { for k, v in aws_service_discovery_http_namespace.this : k => v.arn }
}

output "services" {
  description = "Mapa completo com metadados de cada Serviço ECS criado"
  value = {
    for k, v in aws_ecs_service.this : k => {
      id                  = v.id
      name                = v.name
      cluster             = v.cluster
      task_definition_arn = aws_ecs_task_definition.this[k].arn
      exposure            = local.services[k].exposure
    }
  }
}

output "task_definition_arns" {
  description = "Mapa com o ARN de cada Task Definition criada"
  value       = { for k, v in aws_ecs_task_definition.this : k => v.arn }
}

output "log_group_names" {
  description = "Mapa com o nome de cada CloudWatch Log Group criado (chave: '<servico>|<container>')"
  value       = { for k, v in aws_cloudwatch_log_group.this : k => v.name }
}
