terraform {
  required_version = "= 1.14.7"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75.0"
    }
  }
}

provider "aws" {
  region = "sa-east-1"
}

module "acm" {
  source = "../../"

  default_tags = {
    managed_by  = "terraform"
    environment = "prod"
  }

  certificates = {
    "edge-cloudfront" = {
      domain_name               = "app.example.com"
      subject_alternative_names = ["*.app.example.com"]
      region                    = "us-east-1"
      route53_zone_id           = "Z0123456789ABCDEF"
      validate_certificate      = true
    }

    "alb-regional" = {
      domain_name          = "internal.example.com"
      route53_zone_id      = "Z0123456789ABCDEF"
      validate_certificate = true
      key_algorithm        = "EC_prime256v1"
    }
  }
}

output "certificates" {
  value = module.acm.certificates
}
