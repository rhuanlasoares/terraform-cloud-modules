mock_provider "google" {}

# Cenário 1: Backend interno (INGRESS_TRAFFIC_INTERNAL_ONLY, IAM obrigatório) e Frontend (INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER, default_uri_disabled e invoker_iam_disabled = true)
run "cria_cloud_run_backend_e_frontend" {
  command = plan

  variables {
    default_labels = {
      managed_by = "terraform"
      env        = "default"
    }
    services = {
      "orders-api" = {
        project_id      = "prj-test-123"
        location        = "southamerica-east1"
        exposure        = "backend"
        service_account = "sa-api@prj-test-123.iam.gserviceaccount.com"
        labels = {
          env = "prod"
        }
        vpc_access = {
          network    = "projects/prj-test-123/global/networks/vpc-prod"
          subnetwork = "projects/prj-test-123/regions/southamerica-east1/subnetworks/sub-app"
          tags       = ["cloud-run-app"]
        }
        containers = {
          "api" = {
            image = "southamerica-east1-docker.pkg.dev/prj-test-123/apps/api:1.0"
            port  = 8080
            secret_env = {
              API_KEY = { secret = "api-key" }
            }
          }
        }
        iam_invokers = {
          "fe" = {
            member = "serviceAccount:sa-fe@prj-test-123.iam.gserviceaccount.com"
          }
        }
      }

      "web-app" = {
        project_id      = "prj-test-123"
        location        = "southamerica-east1"
        exposure        = "frontend"
        service_account = "sa-fe@prj-test-123.iam.gserviceaccount.com"
        containers = {
          "web" = {
            image = "southamerica-east1-docker.pkg.dev/prj-test-123/apps/web:1.0"
            port  = 3000
          }
        }
      }
    }
  }

  assert {
    condition     = length(google_cloud_run_v2_service.this) == 2 && length(google_cloud_run_v2_service_iam_member.this) == 1
    error_message = "Deveriam ser planejados 2 serviços Cloud Run e 1 binding IAM de invocação."
  }

  assert {
    condition     = google_cloud_run_v2_service.this["orders-api"].ingress == "INGRESS_TRAFFIC_INTERNAL_ONLY" && google_cloud_run_v2_service.this["orders-api"].invoker_iam_disabled == false && google_cloud_run_v2_service.this["orders-api"].default_uri_disabled == false
    error_message = "O serviço backend deveria resolver ingress INTERNAL_ONLY e invoker_iam_disabled = false."
  }

  assert {
    condition     = google_cloud_run_v2_service.this["web-app"].ingress == "INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER" && google_cloud_run_v2_service.this["web-app"].invoker_iam_disabled == true && google_cloud_run_v2_service.this["web-app"].default_uri_disabled == true
    error_message = "O serviço frontend deveria resolver ingress INTERNAL_LOAD_BALANCER, default_uri_disabled = true e invoker_iam_disabled = true."
  }

  assert {
    condition     = google_cloud_run_v2_service.this["orders-api"].labels["managed_by"] == "terraform" && google_cloud_run_v2_service.this["orders-api"].labels["env"] == "prod" && google_cloud_run_v2_service.this["orders-api"].labels["exposure"] == "backend"
    error_message = "Labels deveriam mesclar default_labels, labels do serviço e exposure."
  }
}

# Cenário 2: Mapa vazio não deve falhar
run "aceita_mapa_vazio" {
  command = plan

  variables {
    services = {}
  }

  assert {
    condition     = length(google_cloud_run_v2_service.this) == 0 && length(google_cloud_run_v2_service_iam_member.this) == 0
    error_message = "Nenhum recurso deveria ser criado quando services está vazio."
  }
}

# Cenário 3: Teste negativo - Proíbe INGRESS_TRAFFIC_ALL
run "falha_ingress_all_proibido" {
  command = plan

  variables {
    services = {
      "inseguro" = {
        project_id      = "prj-test-123"
        location        = "southamerica-east1"
        exposure        = "frontend"
        ingress         = "INGRESS_TRAFFIC_ALL"
        service_account = "sa@prj-test-123.iam.gserviceaccount.com"
        containers = {
          "web" = { image = "nginx:latest" }
        }
      }
    }
  }

  expect_failures = [
    var.services
  ]
}

# Cenário 4: Teste negativo - Backend não permite invoker_iam_disabled = true
run "falha_backend_com_iam_disabled" {
  command = plan

  variables {
    services = {
      "api-sem-auth" = {
        project_id           = "prj-test-123"
        location             = "southamerica-east1"
        exposure             = "backend"
        invoker_iam_disabled = true
        service_account      = "sa@prj-test-123.iam.gserviceaccount.com"
        containers = {
          "api" = { image = "nginx:latest" }
        }
      }
    }
  }

  expect_failures = [
    var.services
  ]
}

# Cenário 5: Teste negativo - Backend não permite allUsers
run "falha_backend_com_allusers" {
  command = plan

  variables {
    services = {
      "api-publica" = {
        project_id      = "prj-test-123"
        location        = "southamerica-east1"
        exposure        = "backend"
        service_account = "sa@prj-test-123.iam.gserviceaccount.com"
        containers = {
          "api" = { image = "nginx:latest" }
        }
        iam_invokers = {
          "publico" = { member = "allUsers" }
        }
      }
    }
  }

  expect_failures = [
    var.services
  ]
}
