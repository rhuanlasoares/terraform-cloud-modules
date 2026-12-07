output "policy_arns" {
  description = "Mapa com o ARN de cada Customer Managed Policy criada"
  value       = { for k, v in aws_iam_policy.this : k => v.arn }
}

output "policy_ids" {
  description = "Mapa com o ID de cada Customer Managed Policy criada"
  value       = { for k, v in aws_iam_policy.this : k => v.id }
}

output "role_policy_attachments" {
  description = "Mapa consolidado dos attachments (managed e custom) aplicados a Roles"
  value = merge(
    {
      for k, v in aws_iam_role_policy_attachment.managed : k => {
        role       = v.role
        policy_arn = v.policy_arn
        type       = "managed"
      }
    },
    {
      for k, v in aws_iam_role_policy_attachment.custom : k => {
        role       = v.role
        policy_arn = v.policy_arn
        type       = "custom"
      }
    }
  )
}

output "group_policy_attachments" {
  description = "Mapa consolidado dos attachments (managed e custom) aplicados a Groups"
  value = merge(
    {
      for k, v in aws_iam_group_policy_attachment.managed : k => {
        group      = v.group
        policy_arn = v.policy_arn
        type       = "managed"
      }
    },
    {
      for k, v in aws_iam_group_policy_attachment.custom : k => {
        group      = v.group
        policy_arn = v.policy_arn
        type       = "custom"
      }
    }
  )
}
