# 1. Projetos (escopo geral)
resource "google_project_iam_member" "this" {
  for_each = local.project_iam_members

  project = each.value.project_id
  role    = each.value.role
  member  = each.value.member

  dynamic "condition" {
    for_each = each.value.condition != null ? [each.value.condition] : []

    content {
      title       = condition.value.title
      description = condition.value.description
      expression  = condition.value.expression
    }
  }
}

# 2. Pastas (escopo geral)
resource "google_folder_iam_member" "this" {
  for_each = local.folder_iam_members

  folder = each.value.folder_id
  role   = each.value.role
  member = each.value.member

  dynamic "condition" {
    for_each = each.value.condition != null ? [each.value.condition] : []

    content {
      title       = condition.value.title
      description = condition.value.description
      expression  = condition.value.expression
    }
  }
}

# 3. Artifact Registry Repositories (escopo granular)
resource "google_artifact_registry_repository_iam_member" "this" {
  for_each = local.artifact_registry_iam_members

  project    = each.value.project_id
  location   = each.value.location
  repository = each.value.repository
  role       = each.value.role
  member     = each.value.member

  dynamic "condition" {
    for_each = each.value.condition != null ? [each.value.condition] : []

    content {
      title       = condition.value.title
      description = condition.value.description
      expression  = condition.value.expression
    }
  }
}

# 4. Secret Manager Secrets (escopo granular)
resource "google_secret_manager_secret_iam_member" "this" {
  for_each = local.secret_manager_iam_members

  project   = each.value.project_id
  secret_id = each.value.secret_id
  role      = each.value.role
  member    = each.value.member

  dynamic "condition" {
    for_each = each.value.condition != null ? [each.value.condition] : []

    content {
      title       = condition.value.title
      description = condition.value.description
      expression  = condition.value.expression
    }
  }
}

# 5. Cloud Storage Buckets (escopo granular)
resource "google_storage_bucket_iam_member" "this" {
  for_each = local.storage_bucket_iam_members

  bucket = each.value.bucket
  role   = each.value.role
  member = each.value.member

  dynamic "condition" {
    for_each = each.value.condition != null ? [each.value.condition] : []

    content {
      title       = condition.value.title
      description = condition.value.description
      expression  = condition.value.expression
    }
  }
}

# 6. Pub/Sub Topics (escopo granular)
resource "google_pubsub_topic_iam_member" "this" {
  for_each = local.pubsub_topic_iam_members

  project = each.value.project_id
  topic   = each.value.topic
  role    = each.value.role
  member  = each.value.member

  dynamic "condition" {
    for_each = each.value.condition != null ? [each.value.condition] : []

    content {
      title       = condition.value.title
      description = condition.value.description
      expression  = condition.value.expression
    }
  }
}

# 7. Pub/Sub Subscriptions (escopo granular)
resource "google_pubsub_subscription_iam_member" "this" {
  for_each = local.pubsub_subscription_iam_members

  project      = each.value.project_id
  subscription = each.value.subscription
  role         = each.value.role
  member       = each.value.member

  dynamic "condition" {
    for_each = each.value.condition != null ? [each.value.condition] : []

    content {
      title       = condition.value.title
      description = condition.value.description
      expression  = condition.value.expression
    }
  }
}

# 8. Service Accounts (escopo granular)
resource "google_service_account_iam_member" "this" {
  for_each = local.service_account_iam_members

  service_account_id = each.value.service_account_id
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
