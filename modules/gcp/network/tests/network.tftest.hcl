mock_provider "google" {}

# Cenário 1: Apenas VPC, Subnet e PSA (sem Router e sem NAT)
run "cria_apenas_vpc_subnet_psa" {
  command = plan

  variables {
    default_labels = {
      managed_by = "terraform"
      env        = "default"
    }
    networks = {
      "vpc-test-partial" = {
        project_id = "prj-test-123"
        labels = {
          env = "dev"
        }
        subnets = {
          "subnet-app" = {
            region        = "southamerica-east1"
            ip_cidr_range = "10.0.1.0/24"
          }
        }
        psa = {
          address       = "10.10.0.0"
          prefix_length = 20
          labels = {
            purpose = "psa"
          }
        }
      }
    }
  }

  assert {
    condition     = google_compute_global_address.psa_range["vpc-test-partial"].labels["managed_by"] == "terraform" && google_compute_global_address.psa_range["vpc-test-partial"].labels["env"] == "dev" && google_compute_global_address.psa_range["vpc-test-partial"].labels["purpose"] == "psa"
    error_message = "O endereço PSA deveria mesclar default_labels, labels da VPC e labels do PSA."
  }

  assert {
    condition     = length(google_compute_network.vpc) == 1
    error_message = "A VPC deveria ter sido planejada."
  }

  assert {
    condition     = length(google_compute_subnetwork.subnet) == 1
    error_message = "A Subnet deveria ter sido planejada."
  }

  assert {
    condition     = length(google_service_networking_connection.psa_connection) == 1
    error_message = "A conexão PSA deveria ter sido planejada."
  }

  assert {
    condition     = length(google_compute_router.router) == 0 && length(google_compute_router_nat.nat) == 0
    error_message = "Routers e NATs não deveriam existir quando omitidos."
  }
}

# Cenário 2: Topologia completa com Router e NAT
run "cria_topologia_completa" {
  command = plan

  variables {
    networks = {
      "vpc-test-full" = {
        project_id = "prj-test-123"
        routers = {
          "router-sa" = {
            region = "southamerica-east1"
          }
        }
        nats = {
          "nat-sa" = {
            router_name = "router-sa"
            region      = "southamerica-east1"
          }
        }
      }
    }
  }

  assert {
    condition     = length(google_compute_router.router) == 1
    error_message = "O Cloud Router deveria ter sido planejado."
  }

  assert {
    condition     = length(google_compute_router_nat.nat) == 1
    error_message = "O Cloud NAT deveria ter sido planejado."
  }
}

# Cenário 3: Teste negativo (Validação de erro quando Router não existe)
run "falha_nat_sem_router_valido" {
  command = plan

  variables {
    networks = {
      "vpc-test-invalid" = {
        project_id = "prj-test-123"
        nats = {
          "nat-quebrado" = {
            router_name = "router-inexistente"
            region      = "southamerica-east1"
          }
        }
      }
    }
  }

  expect_failures = [
    var.networks
  ]
}
