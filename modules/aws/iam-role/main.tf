# 1. IAM Roles
resource "aws_iam_role" "this" {
  for_each = local.roles

  name                  = each.value.name
  description           = each.value.description
  path                  = each.value.path
  assume_role_policy    = each.value.assume_role_policy
  max_session_duration  = each.value.max_session_duration
  permissions_boundary  = each.value.permissions_boundary
  force_detach_policies = each.value.force_detach_policies
  tags                  = each.value.tags
}

# 2. IAM Instance Profiles (opcional, para EC2)
resource "aws_iam_instance_profile" "this" {
  for_each = local.instance_profiles

  name = each.value.name
  path = each.value.path
  role = aws_iam_role.this[each.key].name
  tags = each.value.tags
}
