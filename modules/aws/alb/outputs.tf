output "albs" {
  description = "Mapa completo com metadados de cada ALB criado"
  value = {
    for k, v in aws_lb.this : k => {
      id       = v.id
      arn      = v.arn
      dns_name = v.dns_name
      zone_id  = v.zone_id
      internal = v.internal
    }
  }
}

output "arns" {
  description = "Mapa com o ARN de cada ALB criado"
  value       = { for k, v in aws_lb.this : k => v.arn }
}

output "dns_names" {
  description = "Mapa com o DNS Name de cada ALB criado"
  value       = { for k, v in aws_lb.this : k => v.dns_name }
}

output "target_group_arns" {
  description = "Mapa com o ARN de cada Target Group criado (chave: '<alb>|<target_group>')"
  value       = { for k, v in aws_lb_target_group.this : k => v.arn }
}
