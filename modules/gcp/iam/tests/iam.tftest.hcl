mock_provider "google" {}

# Cenário 1: Permissões gerais em projeto + granular com fallback de default_project_id
run "cria_bindings_com_default_project_id" {
  command = plan

  variables {
    iam_bindings = {
      "sa-example" = {
        member             = "serviceAccount:sa-example@prj-example.iam.gserviceaccount.com"
        default_project_id = "prj-example"

        projects = {
          "prj-example" = {
            roles = ["roles/logging.logWriter", "roles/monitoring.metricWriter"]
          }
        }

        artifact_registry_repositories = {
          "app-docker" = {
            location   = "southamerica-east1"
            repository = "app-docker"
            roles      = ["roles/artifactregistry.reader"]
          }
        }

        secret_manager_secrets = {
          "db-pass" = {
            project_id = "prj-example-2"
            secret_id  = "prod-db-password"
            roles      = ["roles/secretmanager.secretAccessor"]
          }
        }
      }
    }
  }

  assert {
    condition     = length(google_project_iam_member.this) == 2
    error_message = "Deveriam ser planejados 2 bindings de projeto."
  }

  assert {
    condition     = google_artifact_registry_repository_iam_member.this["sa-example|app-docker|roles/artifactregistry.reader"].project == "prj-example"
    error_message = "O recurso de Artifact Registry deveria herdar default_project_id quando project_id é omitido."
  }

  assert {
    condition     = google_secret_manager_secret_iam_member.this["sa-example|db-pass|roles/secretmanager.secretAccessor"].project == "prj-example-2"
    error_message = "O recurso de Secret Manager deveria sobrescrever default_project_id com project_id explícito."
  }

  assert {
    condition     = length(google_folder_iam_member.this) == 0 && length(google_storage_bucket_iam_member.this) == 0
    error_message = "Escopos omitidos não deveriam gerar recursos."
  }
}

# Cenário 2: Cobertura completa de todos os escopos (geral + granular) com IAM Condition
run "cria_todos_escopos_com_condition" {
  command = plan

  variables {
    iam_bindings = {
      "sa-full" = {
        member             = "serviceAccount:sa-full@prj-prod.iam.gserviceaccount.com"
        default_project_id = "prj-prod"

        projects = {
          "prod-temp" = {
            project_id = "prj-prod"
            roles      = ["roles/viewer"]
            condition = {
              title       = "temp_access"
              description = "Acesso temporário"
              expression  = "request.time < timestamp('2026-12-31T23:59:59Z')"
            }
          }
        }

        folders = {
          "folders/123456" = {
            roles = ["roles/resourcemanager.folderViewer"]
          }
        }

        storage_buckets = {
          "assets" = {
            bucket = "prj-prod-assets"
            roles  = ["roles/storage.objectViewer"]
          }
        }

        pubsub_topics = {
          "events" = {
            topic = "orders-events"
            roles = ["roles/pubsub.publisher"]
          }
        }

        pubsub_subscriptions = {
          "worker" = {
            subscription = "orders-worker"
            roles        = ["roles/pubsub.subscriber"]
          }
        }

        service_accounts = {
          "target-sa" = {
            service_account_id = "projects/prj-shared/serviceAccounts/sa-target@prj-shared.iam.gserviceaccount.com"
            roles              = ["roles/iam.serviceAccountTokenCreator"]
          }
        }
      }
    }
  }

  assert {
    condition     = google_project_iam_member.this["sa-full|prod-temp|roles/viewer"].project == "prj-prod"
    error_message = "O binding de projeto deveria usar project_id explícito quando a chave é descritiva."
  }

  assert {
    condition     = google_project_iam_member.this["sa-full|prod-temp|roles/viewer"].condition[0].title == "temp_access"
    error_message = "A IAM Condition deveria ser aplicada ao binding de projeto."
  }

  assert {
    condition     = length(google_folder_iam_member.this) == 1 && length(google_storage_bucket_iam_member.this) == 1 && length(google_pubsub_topic_iam_member.this) == 1 && length(google_pubsub_subscription_iam_member.this) == 1 && length(google_service_account_iam_member.this) == 1
    error_message = "Todos os escopos declarados (folder, bucket, pubsub topic/subscription e service account) deveriam ser planejados."
  }
}

# Cenário 3: Mapa vazio não deve falhar
run "aceita_mapa_vazio" {
  command = plan

  variables {
    iam_bindings = {}
  }

  assert {
    condition     = length(google_project_iam_member.this) == 0 && length(google_artifact_registry_repository_iam_member.this) == 0
    error_message = "Nenhum recurso deveria ser criado quando iam_bindings está vazio."
  }
}

# Cenário 4: Teste negativo - recurso granular sem project_id nem default_project_id
run "falha_recurso_sem_project_id" {
  command = plan

  variables {
    iam_bindings = {
      "sa-sem-projeto" = {
        member = "serviceAccount:sa@prj.iam.gserviceaccount.com"
        artifact_registry_repositories = {
          "repo-sem-projeto" = {
            location   = "southamerica-east1"
            repository = "app-docker"
            roles      = ["roles/artifactregistry.reader"]
          }
        }
      }
    }
  }

  expect_failures = [
    var.iam_bindings
  ]
}

# Cenário 5: Teste negativo - member sem prefixo IAM válido
run "falha_member_invalido" {
  command = plan

  variables {
    iam_bindings = {
      "invalido" = {
        member = "devs@example.com"
        projects = {
          "prj-1" = {
            roles = ["roles/viewer"]
          }
        }
      }
    }
  }

  expect_failures = [
    var.iam_bindings
  ]
}

# Cenário 6: Teste negativo - role em formato inválido
run "falha_role_invalida" {
  command = plan

  variables {
    iam_bindings = {
      "sa-role-invalida" = {
        member = "serviceAccount:sa@prj.iam.gserviceaccount.com"
        projects = {
          "prj-1" = {
            roles = ["viewer"]
          }
        }
      }
    }
  }

  expect_failures = [
    var.iam_bindings
  ]
}

# Cenário 7: Teste negativo - condition com expression vazia
run "falha_condition_vazia" {
  command = plan

  variables {
    iam_bindings = {
      "sa-cond-invalida" = {
        member = "serviceAccount:sa@prj.iam.gserviceaccount.com"
        projects = {
          "prj-1" = {
            roles = ["roles/viewer"]
            condition = {
              title      = "condicao_quebrada"
              expression = "   "
            }
          }
        }
      }
    }
  }

  expect_failures = [
    var.iam_bindings
  ]
}
