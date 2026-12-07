# 1. Customer Managed Policies reutilizáveis
resource "aws_iam_policy" "this" {
  for_each = local.policies

  name        = each.value.name
  description = each.value.description
  path        = each.value.path
  policy      = each.value.policy
  tags        = each.value.tags
}

# 2. Attachments de Managed Policies externas / AWS Managed em Roles
resource "aws_iam_role_policy_attachment" "managed" {
  for_each = local.role_managed_attachments

  role       = each.value.role_name
  policy_arn = each.value.policy_arn
}

# 3. Attachments de Customer Managed Policies (criadas por var.policies) em Roles
resource "aws_iam_role_policy_attachment" "custom" {
  for_each = local.role_custom_attachments

  role       = each.value.role_name
  policy_arn = contains(keys(aws_iam_policy.this), each.value.policy_name) ? aws_iam_policy.this[each.value.policy_name].arn : "arn:aws:iam::000000000000:policy/invalid"

  lifecycle {
    precondition {
      condition     = contains(keys(var.policies), each.value.policy_name)
      error_message = "Erro de configuração: A policy referenciada em 'role_bindings.*.policy_names' precisa estar declarada em 'var.policies'."
    }
  }
}

# 4. Inline Policies granulares dedicadas a Roles
resource "aws_iam_role_policy" "inline" {
  for_each = local.role_inline_policies

  name   = each.value.name
  role   = each.value.role_name
  policy = each.value.policy
}

# 5. Attachments de Managed Policies externas / AWS Managed em Groups
resource "aws_iam_group_policy_attachment" "managed" {
  for_each = local.group_managed_attachments

  group      = each.value.group_name
  policy_arn = each.value.policy_arn
}

# 6. Attachments de Customer Managed Policies (criadas por var.policies) em Groups
resource "aws_iam_group_policy_attachment" "custom" {
  for_each = local.group_custom_attachments

  group      = each.value.group_name
  policy_arn = contains(keys(aws_iam_policy.this), each.value.policy_name) ? aws_iam_policy.this[each.value.policy_name].arn : "arn:aws:iam::000000000000:policy/invalid"

  lifecycle {
    precondition {
      condition     = contains(keys(var.policies), each.value.policy_name)
      error_message = "Erro de configuração: A policy referenciada em 'group_bindings.*.policy_names' precisa estar declarada em 'var.policies'."
    }
  }
}

# 7. Inline Policies granulares dedicadas a Groups
resource "aws_iam_group_policy" "inline" {
  for_each = local.group_inline_policies

  name   = each.value.name
  group  = each.value.group_name
  policy = each.value.policy
}
