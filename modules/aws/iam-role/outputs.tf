output "roles" {
  description = "Mapa completo com metadados de cada IAM Role criada (e Instance Profile quando habilitado)"
  value = {
    for k, v in aws_iam_role.this : k => {
      id                    = v.id
      name                  = v.name
      arn                   = v.arn
      unique_id             = v.unique_id
      instance_profile_arn  = try(aws_iam_instance_profile.this[k].arn, null)
      instance_profile_name = try(aws_iam_instance_profile.this[k].name, null)
    }
  }
}

output "arns" {
  description = "Mapa com o ARN de cada IAM Role criada"
  value       = { for k, v in aws_iam_role.this : k => v.arn }
}

output "names" {
  description = "Mapa com o nome de cada IAM Role criada"
  value       = { for k, v in aws_iam_role.this : k => v.name }
}

output "instance_profile_arns" {
  description = "Mapa com o ARN dos Instance Profiles criados"
  value       = { for k, v in aws_iam_instance_profile.this : k => v.arn }
}
