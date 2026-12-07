mock_provider "aws" {}

# Cenário 1: Role básica para EC2 com Instance Profile e precedência de tags
run "cria_role_ec2_com_instance_profile" {
  command = plan

  variables {
    default_tags = {
      managed_by = "terraform"
      env        = "default"
    }
    roles = {
      "role-ec2-app" = {
        create_instance_profile = true
        tags = {
          env  = "dev"
          team = "backend"
        }
        trust = {
          services = ["ec2.amazonaws.com"]
        }
      }
    }
  }

  assert {
    condition     = length(aws_iam_role.this) == 1
    error_message = "A IAM Role deveria ter sido planejada."
  }

  assert {
    condition     = length(aws_iam_instance_profile.this) == 1
    error_message = "O Instance Profile deveria ser criado quando create_instance_profile = true."
  }

  assert {
    condition     = aws_iam_role.this["role-ec2-app"].tags["managed_by"] == "terraform" && aws_iam_role.this["role-ec2-app"].tags["env"] == "dev" && aws_iam_role.this["role-ec2-app"].tags["Name"] == "role-ec2-app"
    error_message = "As tags da Role deveriam mesclar default_tags, tags da Role e Name."
  }

  assert {
    condition     = jsondecode(aws_iam_role.this["role-ec2-app"].assume_role_policy).Statement[0].Principal.Service[0] == "ec2.amazonaws.com"
    error_message = "A Trust Policy deveria conter ec2.amazonaws.com como serviço confiável."
  }
}

# Cenário 2: Role completa com OIDC (wildcard -> StringLike), Cross-Account com ExternalId e sem Instance Profile
run "cria_role_oidc_e_cross_account" {
  command = plan

  variables {
    roles = {
      "role-cicd" = {
        max_session_duration = 7200
        permissions_boundary = "arn:aws:iam::123456789012:policy/boundary"
        trust = {
          aws_principals = {
            "ops-account" = {
              arns        = ["arn:aws:iam::999999999999:root"]
              external_id = "ext-123"
            }
          }
          oidc = {
            "github" = {
              provider_arn = "arn:aws:iam::123456789012:oidc-provider/token.actions.githubusercontent.com"
              audience     = "sts.amazonaws.com"
              subjects     = ["repo:my-org/my-repo:*"]
            }
          }
        }
      }
    }
  }

  assert {
    condition     = length(aws_iam_instance_profile.this) == 0
    error_message = "Instance Profile não deveria ser criado quando create_instance_profile = false."
  }

  assert {
    condition     = length(jsondecode(aws_iam_role.this["role-cicd"].assume_role_policy).Statement) == 2
    error_message = "A Trust Policy deveria conter 2 statements (aws_principals e oidc)."
  }

  assert {
    condition     = jsondecode(aws_iam_role.this["role-cicd"].assume_role_policy).Statement[0].Condition.StringEquals["sts:ExternalId"] == "ext-123"
    error_message = "O statement cross-account deveria incluir sts:ExternalId."
  }

  assert {
    condition     = contains(keys(jsondecode(aws_iam_role.this["role-cicd"].assume_role_policy).Statement[1].Condition), "StringLike")
    error_message = "Quando um subject OIDC possui wildcard (*), a condição de subject deve usar StringLike."
  }
}

# Cenário 3: Mapa vazio não deve falhar
run "aceita_mapa_vazio" {
  command = plan

  variables {
    roles = {}
  }

  assert {
    condition     = length(aws_iam_role.this) == 0 && length(aws_iam_instance_profile.this) == 0
    error_message = "Nenhum recurso deveria ser criado quando roles está vazio."
  }
}

# Cenário 4: Teste negativo - Role sem nenhuma origem em trust
run "falha_trust_vazio" {
  command = plan

  variables {
    roles = {
      "role-sem-trust" = {
        trust = {}
      }
    }
  }

  expect_failures = [
    var.roles
  ]
}

# Cenário 5: Teste negativo - max_session_duration fora do limite
run "falha_session_duration_invalida" {
  command = plan

  variables {
    roles = {
      "role-duracao-invalida" = {
        max_session_duration = 1800
        trust = {
          services = ["lambda.amazonaws.com"]
        }
      }
    }
  }

  expect_failures = [
    var.roles
  ]
}

# Cenário 6: Teste negativo - provider_arn OIDC inválido
run "falha_oidc_arn_invalido" {
  command = plan

  variables {
    roles = {
      "role-oidc-invalido" = {
        trust = {
          oidc = {
            "gh" = {
              provider_arn = "arn:aws:iam::123456789012:role/not-oidc"
              subjects     = ["repo:org/repo:ref:refs/heads/main"]
            }
          }
        }
      }
    }
  }

  expect_failures = [
    var.roles
  ]
}
