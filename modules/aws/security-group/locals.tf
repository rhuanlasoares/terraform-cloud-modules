locals {
  security_groups = {
    for sg_key, sg in var.security_groups : sg_key => {
      name                   = sg.name_prefix == null ? coalesce(sg.name, sg_key) : null
      name_prefix            = sg.name_prefix
      description            = sg.description
      vpc_id                 = sg.vpc_id
      region                 = sg.region
      revoke_rules_on_delete = sg.revoke_rules_on_delete
      tags = merge(var.default_tags, sg.tags, {
        Name = coalesce(sg.name, sg.name_prefix, sg_key)
      })
    }
  }

  ingress_rules = merge([
    for sg_key, sg in var.security_groups : {
      for rule_key, rule in sg.ingress_rules :
      "${sg_key}|${rule_key}" => {
        sg_key                       = sg_key
        rule_key                     = rule_key
        region                       = sg.region
        description                  = rule.description
        ip_protocol                  = rule.ip_protocol
        from_port                    = rule.from_port
        to_port                      = rule.to_port
        cidr_ipv4                    = rule.cidr_ipv4
        cidr_ipv6                    = rule.cidr_ipv6
        prefix_list_id               = rule.prefix_list_id
        referenced_security_group_id = rule.referenced_security_group_id
        referenced_sg_key            = rule.referenced_sg_key
        tags = merge(var.default_tags, sg.tags, rule.tags, {
          Name = "${sg_key}-ingress-${rule_key}"
        })
      }
    }
  ]...)

  egress_rules = merge([
    for sg_key, sg in var.security_groups : {
      for rule_key, rule in sg.egress_rules :
      "${sg_key}|${rule_key}" => {
        sg_key                       = sg_key
        rule_key                     = rule_key
        region                       = sg.region
        description                  = rule.description
        ip_protocol                  = rule.ip_protocol
        from_port                    = rule.from_port
        to_port                      = rule.to_port
        cidr_ipv4                    = rule.cidr_ipv4
        cidr_ipv6                    = rule.cidr_ipv6
        prefix_list_id               = rule.prefix_list_id
        referenced_security_group_id = rule.referenced_security_group_id
        referenced_sg_key            = rule.referenced_sg_key
        tags = merge(var.default_tags, sg.tags, rule.tags, {
          Name = "${sg_key}-egress-${rule_key}"
        })
      }
    }
  ]...)
}
