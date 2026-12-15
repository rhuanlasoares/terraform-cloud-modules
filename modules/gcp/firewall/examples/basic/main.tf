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
    "allow-internal-healthcheck" = {
      project_id    = "meu-projeto-gcp-dev"
      network       = "projects/meu-projeto-gcp-dev/global/networks/vpc-dev"
      description   = "Permite health checks do Google Cloud Load Balancer"
      direction     = "INGRESS"
      source_ranges = ["130.211.0.0/22", "35.191.0.0/16"]
      target_tags   = ["internal-workload"]

      allow = [
        {
          protocol = "tcp"
          ports    = ["8080"]
        }
      ]
    }
  }
}

output "ids" {
  value = module.firewall.ids
}
