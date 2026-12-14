mock_provider "google" {}

# Cenário 1: Cria regras INGRESS e EGRESS válidas
run "cria_regras_ingress_e_egress" {
  command = plan

  variables {
    firewalls = {
      "allow-cloudrun-db" = {
        project_id   = "prj-test-123"
        network      = "projects/prj-test-123/global/networks/vpc-prod"
        direction    = "INGRESS"
        source_tags  = ["cloud-run-app"]
        target_tags  = ["postgres"]
        log_metadata = "INCLUDE_ALL_METADATA"
        allow = [
          {
            protocol = "tcp"
            ports    = ["5432"]
          }
        ]
      }
      "deny-egress-all" = {
        project_id         = "prj-test-123"
        network            = "projects/prj-test-123/global/networks/vpc-prod"
        direction          = "EGRESS"
        priority           = 60000
        destination_ranges = ["0.0.0.0/0"]
        target_tags        = ["isolated"]
        deny = [
          {
            protocol = "all"
          }
        ]
      }
    }
  }

  assert {
    condition     = length(google_compute_firewall.this) == 2
    error_message = "Deveriam ser planejadas 2 regras de firewall."
  }

  assert {
    condition     = google_compute_firewall.this["allow-cloudrun-db"].name == "allow-cloudrun-db" && google_compute_firewall.this["allow-cloudrun-db"].log_config[0].metadata == "INCLUDE_ALL_METADATA"
    error_message = "O nome e o log_config da regra deveriam corresponder aos configurados."
  }
}

# Cenário 2: Mapa vazio não deve falhar
run "aceita_mapa_vazio" {
  command = plan

  variables {
    firewalls = {}
  }

  assert {
    condition     = length(google_compute_firewall.this) == 0
    error_message = "Nenhuma regra deveria ser criada quando firewalls está vazio."
  }
}

# Cenário 3: Teste negativo - allow e deny simultâneos
run "falha_allow_e_deny_juntos" {
  command = plan

  variables {
    firewalls = {
      "regra-invalida" = {
        project_id    = "prj-test-123"
        network       = "vpc-prod"
        source_ranges = ["10.0.0.0/8"]
        allow         = [{ protocol = "tcp", ports = ["80"] }]
        deny          = [{ protocol = "tcp", ports = ["22"] }]
      }
    }
  }

  expect_failures = [
    var.firewalls
  ]
}

# Cenário 4: Teste negativo - EGRESS com source_ranges
run "falha_egress_com_source_ranges" {
  command = plan

  variables {
    firewalls = {
      "egress-invalido" = {
        project_id         = "prj-test-123"
        network            = "vpc-prod"
        direction          = "EGRESS"
        source_ranges      = ["10.0.0.0/8"]
        destination_ranges = ["0.0.0.0/0"]
        deny               = [{ protocol = "all" }]
      }
    }
  }

  expect_failures = [
    var.firewalls
  ]
}
