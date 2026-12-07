# 1. Service Accounts
resource "google_service_account" "this" {
  for_each = local.service_accounts

  project                      = each.value.project_id
  account_id                   = each.value.account_id
  display_name                 = each.value.display_name
  description                  = each.value.description
  disabled                     = each.value.disabled
  create_ignore_already_exists = each.value.create_ignore_already_exists
}

# 2. Permissões IAM sobre a própria Service Account (Impersonation / Workload Identity)
resource "google_service_account_iam_member" "this" {
  for_each = local.sa_iam_members

  service_account_id = google_service_account.this[each.value.sa_key].name
  role               = each.value.role
  member             = each.value.member

  dynamic "condition" {
    for_each = each.value.condition != null ? [each.value.condition] : []

    content {
      title       = condition.value.title
      description = condition.value.description
      expression  = condition.value.expression
    }
  }
}
