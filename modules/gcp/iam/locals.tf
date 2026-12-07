locals {
  # 1. Projetos (escopo geral)
  project_iam_members = {
    for item in flatten([
      for binding_key, b in var.iam_bindings : [
        for proj_key, cfg in b.projects : [
          for role in cfg.roles : {
            key        = "${binding_key}|${proj_key}|${role}"
            project_id = coalesce(cfg.project_id, proj_key)
            member     = b.member
            role       = role
            condition  = cfg.condition
          }
        ]
      ]
    ]) : item.key => item
  }

  # 2. Pastas (escopo geral)
  folder_iam_members = {
    for item in flatten([
      for binding_key, b in var.iam_bindings : [
        for folder_key, cfg in b.folders : [
          for role in cfg.roles : {
            key       = "${binding_key}|${folder_key}|${role}"
            folder_id = coalesce(cfg.folder_id, folder_key)
            member    = b.member
            role      = role
            condition = cfg.condition
          }
        ]
      ]
    ]) : item.key => item
  }

  # 3. Artifact Registry Repositories (escopo granular)
  artifact_registry_iam_members = {
    for item in flatten([
      for binding_key, b in var.iam_bindings : [
        for repo_key, cfg in b.artifact_registry_repositories : [
          for role in cfg.roles : {
            key        = "${binding_key}|${repo_key}|${role}"
            project_id = coalesce(cfg.project_id, b.default_project_id)
            location   = cfg.location
            repository = cfg.repository
            member     = b.member
            role       = role
            condition  = cfg.condition
          }
        ]
      ]
    ]) : item.key => item
  }

  # 4. Secret Manager Secrets (escopo granular)
  secret_manager_iam_members = {
    for item in flatten([
      for binding_key, b in var.iam_bindings : [
        for secret_key, cfg in b.secret_manager_secrets : [
          for role in cfg.roles : {
            key        = "${binding_key}|${secret_key}|${role}"
            project_id = coalesce(cfg.project_id, b.default_project_id)
            secret_id  = cfg.secret_id
            member     = b.member
            role       = role
            condition  = cfg.condition
          }
        ]
      ]
    ]) : item.key => item
  }

  # 5. Cloud Storage Buckets (escopo granular)
  storage_bucket_iam_members = {
    for item in flatten([
      for binding_key, b in var.iam_bindings : [
        for bucket_key, cfg in b.storage_buckets : [
          for role in cfg.roles : {
            key       = "${binding_key}|${bucket_key}|${role}"
            bucket    = cfg.bucket
            member    = b.member
            role      = role
            condition = cfg.condition
          }
        ]
      ]
    ]) : item.key => item
  }

  # 6. Pub/Sub Topics (escopo granular)
  pubsub_topic_iam_members = {
    for item in flatten([
      for binding_key, b in var.iam_bindings : [
        for topic_key, cfg in b.pubsub_topics : [
          for role in cfg.roles : {
            key        = "${binding_key}|${topic_key}|${role}"
            project_id = coalesce(cfg.project_id, b.default_project_id)
            topic      = cfg.topic
            member     = b.member
            role       = role
            condition  = cfg.condition
          }
        ]
      ]
    ]) : item.key => item
  }

  # 7. Pub/Sub Subscriptions (escopo granular)
  pubsub_subscription_iam_members = {
    for item in flatten([
      for binding_key, b in var.iam_bindings : [
        for sub_key, cfg in b.pubsub_subscriptions : [
          for role in cfg.roles : {
            key          = "${binding_key}|${sub_key}|${role}"
            project_id   = coalesce(cfg.project_id, b.default_project_id)
            subscription = cfg.subscription
            member       = b.member
            role         = role
            condition    = cfg.condition
          }
        ]
      ]
    ]) : item.key => item
  }

  # 8. Service Accounts (escopo granular, ex.: impersonation cross-project)
  service_account_iam_members = {
    for item in flatten([
      for binding_key, b in var.iam_bindings : [
        for sa_key, cfg in b.service_accounts : [
          for role in cfg.roles : {
            key                = "${binding_key}|${sa_key}|${role}"
            service_account_id = cfg.service_account_id
            member             = b.member
            role               = role
            condition          = cfg.condition
          }
        ]
      ]
    ]) : item.key => item
  }
}
