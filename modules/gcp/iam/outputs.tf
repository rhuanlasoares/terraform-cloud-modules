output "project_iam_members" {
  description = "Mapa dos bindings IAM aplicados em projetos"
  value = {
    for k, v in google_project_iam_member.this : k => {
      project = v.project
      role    = v.role
      member  = v.member
    }
  }
}

output "folder_iam_members" {
  description = "Mapa dos bindings IAM aplicados em pastas"
  value = {
    for k, v in google_folder_iam_member.this : k => {
      folder = v.folder
      role   = v.role
      member = v.member
    }
  }
}

output "artifact_registry_iam_members" {
  description = "Mapa dos bindings IAM aplicados em repositórios do Artifact Registry"
  value = {
    for k, v in google_artifact_registry_repository_iam_member.this : k => {
      project    = v.project
      location   = v.location
      repository = v.repository
      role       = v.role
      member     = v.member
    }
  }
}

output "secret_manager_iam_members" {
  description = "Mapa dos bindings IAM aplicados em secrets do Secret Manager"
  value = {
    for k, v in google_secret_manager_secret_iam_member.this : k => {
      project   = v.project
      secret_id = v.secret_id
      role      = v.role
      member    = v.member
    }
  }
}

output "storage_bucket_iam_members" {
  description = "Mapa dos bindings IAM aplicados em buckets do Cloud Storage"
  value = {
    for k, v in google_storage_bucket_iam_member.this : k => {
      bucket = v.bucket
      role   = v.role
      member = v.member
    }
  }
}

output "pubsub_topic_iam_members" {
  description = "Mapa dos bindings IAM aplicados em tópicos do Pub/Sub"
  value = {
    for k, v in google_pubsub_topic_iam_member.this : k => {
      project = v.project
      topic   = v.topic
      role    = v.role
      member  = v.member
    }
  }
}

output "pubsub_subscription_iam_members" {
  description = "Mapa dos bindings IAM aplicados em subscriptions do Pub/Sub"
  value = {
    for k, v in google_pubsub_subscription_iam_member.this : k => {
      project      = v.project
      subscription = v.subscription
      role         = v.role
      member       = v.member
    }
  }
}

output "service_account_iam_members" {
  description = "Mapa dos bindings IAM aplicados em Service Accounts"
  value = {
    for k, v in google_service_account_iam_member.this : k => {
      service_account_id = v.service_account_id
      role               = v.role
      member             = v.member
    }
  }
}
