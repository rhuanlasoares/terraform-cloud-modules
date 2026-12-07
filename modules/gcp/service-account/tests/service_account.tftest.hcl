mock_provider "google" {}

# Cenário 1: Criação básica usando a chave do mapa como account_id e defaults
run "cria_service_account_basica" {
  command = plan

  variables {
    service_accounts = {
      "sa-app-basic" = {
        project_id = "prj-test-123"
      }
    }
  }

  assert {
    condition     = length(google_service_account.this) == 1
    error_message = "A Service Account deveria ter sido planejada."
  }

  assert {
    condition     = google_service_account.this["sa-app-basic"].account_id == "sa-app-basic"
    error_message = "O account_id deveria herdar a chave do mapa quando omitido."
  }

  assert {
    condition     = google_service_account.this["sa-app-basic"].display_name == "sa-app-basic"
    error_message = "O display_name deveria herdar o account_id quando omitido."
  }

  assert {
    condition     = length(google_service_account_iam_member.this) == 0
    error_message = "Nenhum binding IAM sobre a SA deveria ser criado quando iam_members é omitido."
  }
}

# Cenário 2: Multi-projeto com account_id explícito e iam_members (WIF + Impersonation com condition)
run "cria_service_account_completa_com_iam" {
  command = plan

  variables {
    service_accounts = {
      "prod-api" = {
        project_id   = "prj-prod-123"
        account_id   = "sa-app-api"
        display_name = "API Prod SA"
        description  = "SA de produção"

        iam_members = {
          "wif-github" = {
            member = "principalSet://iam.googleapis.com/projects/123456/locations/global/workloadIdentityPools/github/attribute.repository/org/repo"
            roles  = ["roles/iam.workloadIdentityUser"]
          }
          "impersonate-admins" = {
            member = "group:admins@example.com"
            roles  = ["roles/iam.serviceAccountTokenCreator", "roles/iam.serviceAccountUser"]
            condition = {
              title      = "temporario"
              expression = "request.time < timestamp('2026-12-31T23:59:59Z')"
            }
          }
        }
      }

      "dev-api" = {
        project_id = "prj-dev-123"
        account_id = "sa-app-api"
      }
    }
  }

  assert {
    condition     = length(google_service_account.this) == 2
    error_message = "Ambas as Service Accounts deveriam ser planejadas."
  }

  assert {
    condition     = google_service_account.this["prod-api"].account_id == "sa-app-api" && google_service_account.this["dev-api"].account_id == "sa-app-api"
    error_message = "O mesmo account_id deveria ser aceito em projetos diferentes com chaves lógicas distintas."
  }

  assert {
    condition     = length(google_service_account_iam_member.this) == 3
    error_message = "Deveriam ser planejados 3 bindings IAM sobre a SA (1 WIF + 2 impersonation)."
  }

  assert {
    condition     = google_service_account_iam_member.this["prod-api|impersonate-admins|roles/iam.serviceAccountTokenCreator"].condition[0].title == "temporario"
    error_message = "A condition deveria ser propagada para o binding IAM."
  }
}

# Cenário 3: Mapa vazio não deve falhar
run "aceita_mapa_vazio" {
  command = plan

  variables {
    service_accounts = {}
  }

  assert {
    condition     = length(google_service_account.this) == 0 && length(google_service_account_iam_member.this) == 0
    error_message = "Nenhum recurso deveria ser criado quando service_accounts está vazio."
  }
}

# Cenário 4: Teste negativo - account_id inválido (muito curto)
run "falha_account_id_invalido" {
  command = plan

  variables {
    service_accounts = {
      "sa-1" = {
        project_id = "prj-test-123"
      }
    }
  }

  expect_failures = [
    var.service_accounts
  ]
}

# Cenário 5: Teste negativo - member sem prefixo IAM válido
run "falha_member_invalido" {
  command = plan

  variables {
    service_accounts = {
      "sa-valid-name" = {
        project_id = "prj-test-123"
        iam_members = {
          "invalido" = {
            member = "usuario-sem-prefixo@example.com"
            roles  = ["roles/iam.serviceAccountUser"]
          }
        }
      }
    }
  }

  expect_failures = [
    var.service_accounts
  ]
}

# Cenário 6: Teste negativo - role inválida
run "falha_role_invalida" {
  command = plan

  variables {
    service_accounts = {
      "sa-valid-name" = {
        project_id = "prj-test-123"
        iam_members = {
          "admin" = {
            member = "group:admins@example.com"
            roles  = ["iam.serviceAccountUser"]
          }
        }
      }
    }
  }

  expect_failures = [
    var.service_accounts
  ]
}
