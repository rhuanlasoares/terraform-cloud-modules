locals {
  # 1. Customer Managed Policies reutilizáveis
  policies = {
    for policy_key, p in var.policies : policy_key => {
      name        = coalesce(p.name, policy_key)
      description = p.description
      path        = p.path
      tags        = merge(var.default_tags, p.tags, { Name = coalesce(p.name, policy_key) })
      policy = jsonencode({
        Version = "2012-10-17"
        Statement = [
          for st_key in sort(keys(p.statements)) : merge(
            {
              Sid      = replace(st_key, "/[^a-zA-Z0-9]/", "")
              Effect   = p.statements[st_key].effect
              Action   = sort(tolist(p.statements[st_key].actions))
              Resource = sort(tolist(p.statements[st_key].resources))
            },
            {
              for _ in(length(p.statements[st_key].conditions) > 0 ? [1] : []) :
              "Condition" => {
                for test_op in distinct([for c in values(p.statements[st_key].conditions) : c.test]) :
                test_op => {
                  for c_key, c in p.statements[st_key].conditions :
                  c.variable => sort(tolist(c.values)) if c.test == test_op
                }
              }
            }
          )
        ]
      })
    }
  }

  # 2. Attachments de AWS Managed Policies (ou ARNs externos) em Roles
  role_managed_attachments = {
    for item in flatten([
      for binding_key, b in var.role_bindings : [
        for arn in b.managed_policy_arns : {
          key        = "${binding_key}|managed|${arn}"
          role_name  = b.role_name
          policy_arn = arn
        }
      ]
    ]) : item.key => item
  }

  # 3. Attachments de Customer Managed Policies (de var.policies) em Roles
  role_custom_attachments = {
    for item in flatten([
      for binding_key, b in var.role_bindings : [
        for policy_name in b.policy_names : {
          key         = "${binding_key}|custom|${policy_name}"
          role_name   = b.role_name
          policy_name = policy_name
        }
      ]
    ]) : item.key => item
  }

  # 4. Inline Policies granulares dedicadas a Roles
  role_inline_policies = {
    for item in flatten([
      for binding_key, b in var.role_bindings : [
        for pol_key, pol in b.inline_policies : {
          key       = "${binding_key}|${pol_key}"
          name      = pol_key
          role_name = b.role_name
          policy = jsonencode({
            Version = "2012-10-17"
            Statement = [
              for st_key in sort(keys(pol.statements)) : merge(
                {
                  Sid      = replace(st_key, "/[^a-zA-Z0-9]/", "")
                  Effect   = pol.statements[st_key].effect
                  Action   = sort(tolist(pol.statements[st_key].actions))
                  Resource = sort(tolist(pol.statements[st_key].resources))
                },
                {
                  for _ in(length(pol.statements[st_key].conditions) > 0 ? [1] : []) :
                  "Condition" => {
                    for test_op in distinct([for c in values(pol.statements[st_key].conditions) : c.test]) :
                    test_op => {
                      for c_key, c in pol.statements[st_key].conditions :
                      c.variable => sort(tolist(c.values)) if c.test == test_op
                    }
                  }
                }
              )
            ]
          })
        }
      ]
    ]) : item.key => item
  }

  # 5. Attachments de AWS Managed Policies (ou ARNs externos) em Groups
  group_managed_attachments = {
    for item in flatten([
      for binding_key, b in var.group_bindings : [
        for arn in b.managed_policy_arns : {
          key        = "${binding_key}|managed|${arn}"
          group_name = b.group_name
          policy_arn = arn
        }
      ]
    ]) : item.key => item
  }

  # 6. Attachments de Customer Managed Policies (de var.policies) em Groups
  group_custom_attachments = {
    for item in flatten([
      for binding_key, b in var.group_bindings : [
        for policy_name in b.policy_names : {
          key         = "${binding_key}|custom|${policy_name}"
          group_name  = b.group_name
          policy_name = policy_name
        }
      ]
    ]) : item.key => item
  }

  # 7. Inline Policies granulares dedicadas a Groups
  group_inline_policies = {
    for item in flatten([
      for binding_key, b in var.group_bindings : [
        for pol_key, pol in b.inline_policies : {
          key        = "${binding_key}|${pol_key}"
          name       = pol_key
          group_name = b.group_name
          policy = jsonencode({
            Version = "2012-10-17"
            Statement = [
              for st_key in sort(keys(pol.statements)) : merge(
                {
                  Sid      = replace(st_key, "/[^a-zA-Z0-9]/", "")
                  Effect   = pol.statements[st_key].effect
                  Action   = sort(tolist(pol.statements[st_key].actions))
                  Resource = sort(tolist(pol.statements[st_key].resources))
                },
                {
                  for _ in(length(pol.statements[st_key].conditions) > 0 ? [1] : []) :
                  "Condition" => {
                    for test_op in distinct([for c in values(pol.statements[st_key].conditions) : c.test]) :
                    test_op => {
                      for c_key, c in pol.statements[st_key].conditions :
                      c.variable => sort(tolist(c.values)) if c.test == test_op
                    }
                  }
                }
              )
            ]
          })
        }
      ]
    ]) : item.key => item
  }
}
