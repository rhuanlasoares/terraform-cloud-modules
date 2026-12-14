output "security_groups" {
  description = "Mapa completo com metadados de cada Security Group criado"
  value = {
    for k, v in aws_security_group.this : k => {
      id   = v.id
      arn  = v.arn
      name = v.name
    }
  }
}

output "ids" {
  description = "Mapa com o ID de cada Security Group criado"
  value       = { for k, v in aws_security_group.this : k => v.id }
}

output "arns" {
  description = "Mapa com o ARN de cada Security Group criado"
  value       = { for k, v in aws_security_group.this : k => v.arn }
}
