locals {
  # Normalizando metadados de cada Service Account
  service_accounts = {
    for sa_key, sa in var.service_accounts : sa_key => {
      project_id                   = sa.project_id
      account_id                   = coalesce(sa.account_id, sa_key)
      display_name                 = coalesce(sa.display_name, coalesce(sa.account_id, sa_key))
      description                  = sa.description
      disabled                     = sa.disabled
      create_ignore_already_exists = sa.create_ignore_already_exists
    }
  }

  # Achatando permissões IAM aplicadas sobre a própria Service Account
  sa_iam_members = {
    for item in flatten([
      for sa_key, sa in var.service_accounts : [
        for iam_key, iam in sa.iam_members : [
          for role in iam.roles : {
            key       = "${sa_key}|${iam_key}|${role}"
            sa_key    = sa_key
            iam_key   = iam_key
            member    = iam.member
            role      = role
            condition = iam.condition
          }
        ]
      ]
    ]) : item.key => item
  }
}
