locals {
  roles = {
    for role_key, role in var.roles : role_key => {
      name                    = coalesce(role.name, role_key)
      description             = role.description
      path                    = role.path
      max_session_duration    = role.max_session_duration
      permissions_boundary    = role.permissions_boundary
      force_detach_policies   = role.force_detach_policies
      create_instance_profile = role.create_instance_profile
      tags                    = merge(var.default_tags, role.tags, { Name = coalesce(role.name, role_key) })

      assume_role_policy = jsonencode({
        Version = "2012-10-17"
        Statement = concat(
          # 1. Serviços AWS
          length(role.trust.services) > 0 ? [
            {
              Sid       = "TrustAwsServices"
              Effect    = "Allow"
              Principal = { Service = sort(tolist(role.trust.services)) }
              Action    = "sts:AssumeRole"
            }
          ] : [],

          # 2. Contas / Roles AWS (Cross-Account / AssumeRole)
          [
            for p_key, p_cfg in role.trust.aws_principals : merge(
              {
                Sid       = "TrustAwsPrincipal${replace(p_key, "/[^a-zA-Z0-9]/", "")}"
                Effect    = "Allow"
                Principal = { AWS = sort(tolist(p_cfg.arns)) }
                Action    = "sts:AssumeRole"
              },
              {
                for _ in(p_cfg.external_id != null ? [1] : []) :
                "Condition" => {
                  StringEquals = {
                    "sts:ExternalId" = p_cfg.external_id
                  }
                }
              }
            )
          ],

          # 3. Provedores OIDC (GitHub Actions / EKS IRSA)
          [
            for oidc_key, oidc_cfg in role.trust.oidc : {
              Sid       = "TrustOidc${replace(oidc_key, "/[^a-zA-Z0-9]/", "")}"
              Effect    = "Allow"
              Principal = { Federated = oidc_cfg.provider_arn }
              Action    = "sts:AssumeRoleWithWebIdentity"
              Condition = merge(
                {
                  StringEquals = merge(
                    {
                      "${split(":oidc-provider/", oidc_cfg.provider_arn)[1]}:${oidc_cfg.audience_key}" = [oidc_cfg.audience]
                    },
                    {
                      for _ in(anytrue([for s in oidc_cfg.subjects : can(regex("[*?]", s))]) ? [] : [1]) :
                      "${split(":oidc-provider/", oidc_cfg.provider_arn)[1]}:${oidc_cfg.claim_key}" => sort(tolist(oidc_cfg.subjects))
                    }
                  )
                },
                {
                  for _ in(anytrue([for s in oidc_cfg.subjects : can(regex("[*?]", s))]) ? [1] : []) :
                  "StringLike" => {
                    "${split(":oidc-provider/", oidc_cfg.provider_arn)[1]}:${oidc_cfg.claim_key}" = sort(tolist(oidc_cfg.subjects))
                  }
                }
              )
            }
          ],

          # 4. Statements customizados
          [
            for idx, st in role.trust.custom_statements : merge(
              {
                Sid    = coalesce(st.sid, "CustomTrust${idx}")
                Effect = st.effect
                Principal = {
                  for p_type, p_vals in st.principals :
                  p_type => sort(tolist(p_vals))
                }
                Action = sort(tolist(st.actions))
              },
              {
                for _ in(length(st.conditions) > 0 ? [1] : []) :
                "Condition" => {
                  for test_op in distinct([for c in values(st.conditions) : c.test]) :
                  test_op => {
                    for c_key, c in st.conditions :
                    c.variable => sort(tolist(c.values)) if c.test == test_op
                  }
                }
              }
            )
          ]
        )
      })
    }
  }

  instance_profiles = {
    for role_key, role in local.roles : role_key => role
    if role.create_instance_profile
  }
}
