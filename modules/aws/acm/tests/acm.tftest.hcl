mock_provider "aws" {}

# Cenário 1: Certificado simples sem Route53 e certificado CloudFront (us-east-1) com validação Route53
run "cria_certificados_acm" {
  command = plan

  variables {
    default_tags = {
      managed_by = "terraform"
      env        = "default"
    }
    certificates = {
      "simple" = {
        domain_name = "api.example.com"
        tags = {
          env = "dev"
        }
      }
      "cloudfront-cert" = {
        domain_name               = "app.example.com"
        subject_alternative_names = ["www.app.example.com"]
        region                    = "us-east-1"
        route53_zone_id           = "Z1234567890"
        validate_certificate      = true
      }
    }
  }

  assert {
    condition     = length(aws_acm_certificate.this) == 2
    error_message = "Deveriam ser planejados 2 certificados ACM."
  }

  assert {
    condition     = length(aws_route53_record.validation) == 2 && length(aws_acm_certificate_validation.this) == 1
    error_message = "Deveriam ser planejados 2 registros Route53 e 1 validação ACM."
  }

  assert {
    condition     = aws_acm_certificate.this["simple"].tags["managed_by"] == "terraform" && aws_acm_certificate.this["simple"].tags["env"] == "dev" && aws_acm_certificate.this["simple"].tags["Name"] == "api.example.com"
    error_message = "As tags do certificado deveriam seguir a precedência padrão."
  }
}

# Cenário 2: Mapa vazio não deve falhar
run "aceita_mapa_vazio" {
  command = plan

  variables {
    certificates = {}
  }

  assert {
    condition     = length(aws_acm_certificate.this) == 0 && length(aws_route53_record.validation) == 0
    error_message = "Nenhum recurso deveria ser criado quando certificates está vazio."
  }
}

# Cenário 3: Teste negativo - route53_zone_id com validation_method = EMAIL
run "falha_route53_com_email" {
  command = plan

  variables {
    certificates = {
      "invalido" = {
        domain_name       = "app.example.com"
        validation_method = "EMAIL"
        route53_zone_id   = "Z123456"
      }
    }
  }

  expect_failures = [
    var.certificates
  ]
}
