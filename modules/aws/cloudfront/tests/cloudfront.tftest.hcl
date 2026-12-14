mock_provider "aws" {}

# Cenário 1: CloudFront com VPC Origin (ALB interno), Response Headers Policy, OAC e WAFv2
run "cria_cloudfront_com_vpc_origin" {
  command = plan

  variables {
    default_tags = {
      managed_by = "terraform"
      env        = "default"
    }
    vpc_origins = {
      "alb-int" = {
        arn                    = "arn:aws:elasticloadbalancing:sa-east-1:123456789012:loadbalancer/app/alb-int/1234"
        origin_protocol_policy = "http-only"
      }
    }
    response_headers_policies = {
      "sec-headers" = {
        frame_option = "DENY"
      }
    }
    origin_access_controls = {
      "oac-s3" = {}
    }
    distributions = {
      "cdn-app" = {
        aliases             = ["app.example.com"]
        acm_certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/cert-123"
        web_acl_id          = "arn:aws:wafv2:us-east-1:123456789012:global/webacl/waf/123"
        tags = {
          env = "prod"
        }
        origins = {
          "alb" = {
            domain_name    = "internal-alb.sa-east-1.elb.amazonaws.com"
            vpc_origin_key = "alb-int"
          }
          "s3" = {
            domain_name               = "assets.s3.amazonaws.com"
            origin_access_control_key = "oac-s3"
          }
        }
        default_cache_behavior = {
          target_origin_id            = "alb"
          response_headers_policy_key = "sec-headers"
        }
        ordered_cache_behaviors = [
          {
            path_pattern     = "/static/*"
            target_origin_id = "s3"
          }
        ]
      }
    }
  }

  assert {
    condition     = length(aws_cloudfront_vpc_origin.this) == 1 && length(aws_cloudfront_response_headers_policy.this) == 1 && length(aws_cloudfront_origin_access_control.this) == 1 && length(aws_cloudfront_distribution.this) == 1
    error_message = "Deveriam ser planejados VPC Origin, Response Headers Policy, OAC e Distribution."
  }

  assert {
    condition     = aws_cloudfront_distribution.this["cdn-app"].tags["managed_by"] == "terraform" && aws_cloudfront_distribution.this["cdn-app"].tags["env"] == "prod"
    error_message = "As tags da distribuição deveriam mesclar default_tags e tags do recurso."
  }
}

# Cenário 2: Mapas vazios não devem falhar
run "aceita_mapas_vazios" {
  command = plan

  variables {
    vpc_origins               = {}
    origin_access_controls    = {}
    response_headers_policies = {}
    distributions             = {}
  }

  assert {
    condition     = length(aws_cloudfront_distribution.this) == 0 && length(aws_cloudfront_vpc_origin.this) == 0
    error_message = "Nenhum recurso deveria ser criado quando os mapas estão vazios."
  }
}

# Cenário 3: Teste negativo - viewer_protocol_policy = allow-all bloqueado
run "falha_http_allow_all_proibido" {
  command = plan

  variables {
    distributions = {
      "inseguro" = {
        origins = {
          "orig" = {
            domain_name = "origin.example.com"
            custom_origin_config = {
              origin_protocol_policy = "https-only"
            }
          }
        }
        default_cache_behavior = {
          target_origin_id       = "orig"
          viewer_protocol_policy = "allow-all"
        }
      }
    }
  }

  expect_failures = [
    var.distributions
  ]
}

# Cenário 4: Teste negativo - aliases sem acm_certificate_arn
run "falha_aliases_sem_acm" {
  command = plan

  variables {
    distributions = {
      "sem-cert" = {
        aliases = ["app.example.com"]
        origins = {
          "orig" = {
            domain_name = "origin.example.com"
          }
        }
        default_cache_behavior = {
          target_origin_id = "orig"
        }
      }
    }
  }

  expect_failures = [
    var.distributions
  ]
}
