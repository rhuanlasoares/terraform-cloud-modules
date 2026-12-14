# 1. Security Groups
resource "aws_security_group" "this" {
  for_each = local.security_groups

  name                   = each.value.name
  name_prefix            = each.value.name_prefix
  description            = each.value.description
  vpc_id                 = each.value.vpc_id
  region                 = each.value.region
  revoke_rules_on_delete = each.value.revoke_rules_on_delete
  tags                   = each.value.tags

  lifecycle {
    create_before_destroy = true
  }
}

# 2. Regras de Ingress desacopladas
resource "aws_vpc_security_group_ingress_rule" "this" {
  for_each = local.ingress_rules

  security_group_id = aws_security_group.this[each.value.sg_key].id
  region            = each.value.region
  description       = each.value.description
  ip_protocol       = each.value.ip_protocol
  from_port         = each.value.from_port
  to_port           = each.value.to_port
  cidr_ipv4         = each.value.cidr_ipv4
  cidr_ipv6         = each.value.cidr_ipv6
  prefix_list_id    = each.value.prefix_list_id
  referenced_security_group_id = (
    each.value.referenced_sg_key != null
    ? aws_security_group.this[each.value.referenced_sg_key].id
    : each.value.referenced_security_group_id
  )
  tags = each.value.tags
}

# 3. Regras de Egress desacopladas
resource "aws_vpc_security_group_egress_rule" "this" {
  for_each = local.egress_rules

  security_group_id = aws_security_group.this[each.value.sg_key].id
  region            = each.value.region
  description       = each.value.description
  ip_protocol       = each.value.ip_protocol
  from_port         = each.value.from_port
  to_port           = each.value.to_port
  cidr_ipv4         = each.value.cidr_ipv4
  cidr_ipv6         = each.value.cidr_ipv6
  prefix_list_id    = each.value.prefix_list_id
  referenced_security_group_id = (
    each.value.referenced_sg_key != null
    ? aws_security_group.this[each.value.referenced_sg_key].id
    : each.value.referenced_security_group_id
  )
  tags = each.value.tags
}
