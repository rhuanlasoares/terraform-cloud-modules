output "web_acls" {
  description = "Mapa completo com metadados de cada WAFv2 Web ACL criada"
  value = {
    for k, v in aws_wafv2_web_acl.this : k => {
      id       = v.id
      arn      = v.arn
      name     = v.name
      capacity = v.capacity
    }
  }
}

output "arns" {
  description = "Mapa com o ARN de cada WAFv2 Web ACL criada"
  value       = { for k, v in aws_wafv2_web_acl.this : k => v.arn }
}

output "ip_set_arns" {
  description = "Mapa com o ARN de cada IP Set criado"
  value       = { for k, v in aws_wafv2_ip_set.this : k => v.arn }
}
