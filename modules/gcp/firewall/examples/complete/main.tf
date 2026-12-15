terraform {
  required_version = "= 1.14.7"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.12.0"
    }
  }
}

provider "google" {
  region = "southamerica-east1"
}

module "firewall" {
  source = "../../"

  firewalls = {
    "allow-cloudrun-to-redis" = {
      project_id   = "meu-projeto-gcp-prod"
      network      = "projects/meu-projeto-gcp-prod/global/networks/vpc-prod"
      description  = "Permite que Cloud Run com Direct VPC Egress acesse o Memorystore Redis"
      direction    = "INGRESS"
      priority     = 1000
      source_tags  = ["cloud-run-app"]
      target_tags  = ["redis-internal"]
      log_metadata = "INCLUDE_ALL_METADATA"

      allow = [
        {
          protocol = "tcp"
          ports    = ["6379"]
        }
      ]
    }

    "allow-proxy-subnet-to-internal" = {
      project_id    = "meu-projeto-gcp-prod"
      network       = "projects/meu-projeto-gcp-prod/global/networks/vpc-prod"
      description   = "Permite tráfego da Proxy-Only Subnet do Regional/Internal ALB"
      direction     = "INGRESS"
      priority      = 1000
      source_ranges = ["10.129.0.0/23", "130.211.0.0/22", "35.191.0.0/16"]
      target_tags   = ["ilb-backend"]

      allow = [
        {
          protocol = "tcp"
          ports    = ["80", "443", "8080"]
        }
      ]
    }

    "deny-all-egress-untrusted" = {
      project_id         = "meu-projeto-gcp-prod"
      network            = "projects/meu-projeto-gcp-prod/global/networks/vpc-prod"
      description        = "Bloqueia saída irrestrita para workloads restritos"
      direction          = "EGRESS"
      priority           = 65000
      destination_ranges = ["0.0.0.0/0"]
      target_tags        = ["strict-egress"]

      deny = [
        {
          protocol = "all"
        }
      ]
    }
  }
}

output "firewalls" {
  value = module.firewall.firewalls
}
