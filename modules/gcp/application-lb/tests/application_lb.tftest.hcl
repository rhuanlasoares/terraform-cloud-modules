mock_provider "google" {}

# Cenário 1: Global External ALB (Serverless NEG + Cloud Armor + Managed SSL + HTTP Redirect) e Internal ALB
run "cria_external_e_internal_lb" {
  command = plan

  variables {
    default_labels = {
      managed_by = "terraform"
      env        = "default"
    }
    serverless_negs = {
      "neg-fe" = {
        project_id             = "prj-test-123"
        region                 = "southamerica-east1"
        cloud_run_service_name = "web-app"
      }
      "neg-be" = {
        project_id             = "prj-test-123"
        region                 = "southamerica-east1"
        cloud_run_service_name = "orders-api"
      }
    }
    external_lbs = {
      "lb-fe" = {
        project_id           = "prj-test-123"
        managed_ssl_domains  = ["app.example.com"]
        enable_http_redirect = true
        default_backend_key  = "web"
        labels = {
          env = "prod"
        }
        backends = {
          "web" = {
            serverless_neg_key = "neg-fe"
            security_policy    = "projects/prj-test-123/global/securityPolicies/armor-prod"
            custom_response_headers = [
              "X-Frame-Options: DENY"
            ]
          }
        }
      }
    }
    internal_lbs = {
      "ilb-be" = {
        project_id          = "prj-test-123"
        region              = "southamerica-east1"
        network             = "projects/prj-test-123/global/networks/vpc-prod"
        subnetwork          = "projects/prj-test-123/regions/southamerica-east1/subnetworks/subnet-app"
        default_backend_key = "api"
        backends = {
          "api" = {
            serverless_neg_key = "neg-be"
          }
        }
      }
    }
  }

  assert {
    condition     = length(google_compute_region_network_endpoint_group.serverless_neg) == 2 && length(google_compute_backend_service.external) == 1 && length(google_compute_global_forwarding_rule.external_https) == 1 && length(google_compute_global_forwarding_rule.external_http_redirect) == 1
    error_message = "Deveriam ser planejados 2 Serverless NEGs e o Global External ALB completo com redirect HTTP->HTTPS."
  }

  assert {
    condition     = length(google_compute_region_backend_service.internal) == 1 && length(google_compute_forwarding_rule.internal) == 1
    error_message = "Deveria ser planejado o Regional Internal ALB."
  }

  assert {
    condition     = google_compute_global_address.external_ip["lb-fe"].labels["managed_by"] == "terraform" && google_compute_global_address.external_ip["lb-fe"].labels["env"] == "prod"
    error_message = "Labels do IP estático deveriam seguir precedência default_labels -> lb.labels."
  }
}

# Cenário 2: Mapas vazios não devem falhar
run "aceita_mapas_vazios" {
  command = plan

  variables {
    serverless_negs = {}
    external_lbs    = {}
    internal_lbs    = {}
  }

  assert {
    condition     = length(google_compute_region_network_endpoint_group.serverless_neg) == 0 && length(google_compute_backend_service.external) == 0
    error_message = "Nenhum recurso deveria ser criado quando os mapas estão vazios."
  }
}

# Cenário 3: Teste negativo - External LB sem certificado SSL
run "falha_external_lb_sem_ssl" {
  command = plan

  variables {
    serverless_negs = {
      "neg-fe" = {
        project_id             = "prj-test-123"
        region                 = "southamerica-east1"
        cloud_run_service_name = "web-app"
      }
    }
    external_lbs = {
      "lb-inseguro" = {
        project_id          = "prj-test-123"
        default_backend_key = "web"
        backends = {
          "web" = {
            serverless_neg_key = "neg-fe"
          }
        }
      }
    }
  }

  expect_failures = [
    var.external_lbs
  ]
}

# Cenário 4: Teste negativo - default_backend_key inexistente
run "falha_default_backend_inexistente" {
  command = plan

  variables {
    external_lbs = {
      "lb-broken" = {
        project_id          = "prj-test-123"
        managed_ssl_domains = ["app.example.com"]
        default_backend_key = "nao-existe"
        backends = {
          "web" = {
            serverless_neg_id = "projects/prj-test-123/regions/southamerica-east1/networkEndpointGroups/neg"
          }
        }
      }
    }
  }

  expect_failures = [
    var.external_lbs
  ]
}
