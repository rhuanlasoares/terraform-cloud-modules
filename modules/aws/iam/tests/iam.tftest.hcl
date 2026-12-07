mock_provider "aws" {}

# Cenário 1: Customer Managed Policy + Role Binding (Managed, Custom e Inline com Condition) + precedência de tags
run "cria_policies_e_role_bindings_completos" {
  command = plan

  variables {
    default_tags = {
      managed_by = "terraform"
      env        = "default"
    }

    policies = {
      "ecr-pull-app" = {
        description = "Pull apenas do repo app"
        tags = {
          env   = "prod"
          scope = "ecr"
        }
        statements = {
          "ecr-auth" = {
            actions   = ["ecr:GetAuthorizationToken"]
            resources = ["*"]
          }
          "ecr-read" = {
            actions   = ["ecr:BatchGetImage", "ecr:GetDownloadUrlForLayer"]
            resources = ["arn:aws:ecr:us-east-1:123456789012:repository/app"]
          }
        }
      }
    }

    role_bindings = {
      "role-app" = {
        role_name           = "role-app-prod"
        managed_policy_arns = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
        policy_names        = ["ecr-pull-app"]
        inline_policies = {
          "s3-public-prefix" = {
            statements = {
              "list-prefix" = {
                actions   = ["s3:ListBucket"]
                resources = ["arn:aws:s3:::app-bucket"]
                conditions = {
                  "prefix" = {
                    test     = "StringLike"
                    variable = "s3:prefix"
                    values   = ["public/*"]
                  }
                }
              }
            }
          }
        }
      }
    }

    group_bindings = {
      "devs" = {
        group_name   = "developers"
        policy_names = ["ecr-pull-app"]
      }
    }
  }

  assert {
    condition     = length(aws_iam_policy.this) == 1
    error_message = "Deveria planejar exatamente 1 Customer Managed Policy."
  }

  assert {
    condition     = aws_iam_policy.this["ecr-pull-app"].tags["managed_by"] == "terraform" && aws_iam_policy.this["ecr-pull-app"].tags["env"] == "prod" && aws_iam_policy.this["ecr-pull-app"].tags["Name"] == "ecr-pull-app"
    error_message = "As tags da policy deveriam mesclar default_tags, tags da policy e Name."
  }

  assert {
    condition     = length(aws_iam_role_policy_attachment.managed) == 1 && length(aws_iam_role_policy_attachment.custom) == 1
    error_message = "Deveria planejar 1 attachment managed e 1 attachment custom para a Role."
  }

  assert {
    condition     = length(aws_iam_role_policy.inline) == 1
    error_message = "Deveria planejar 1 Inline Policy para a Role."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.inline["role-app|s3-public-prefix"].policy).Statement[0].Condition.StringLike["s3:prefix"][0] == "public/*"
    error_message = "A Condition da Inline Policy deveria ser serializada corretamente no JSON."
  }

  assert {
    condition     = length(aws_iam_group_policy_attachment.custom) == 1
    error_message = "Deveria planejar 1 attachment custom para o Group."
  }
}

# Cenário 2: Mapas vazios não devem falhar
run "aceita_mapas_vazios" {
  command = plan

  variables {
    policies       = {}
    role_bindings  = {}
    group_bindings = {}
  }

  assert {
    condition     = length(aws_iam_policy.this) == 0 && length(aws_iam_role_policy_attachment.managed) == 0 && length(aws_iam_role_policy.inline) == 0
    error_message = "Nenhum recurso deveria ser criado quando todas as variáveis estão vazias."
  }
}

# Cenário 3: Teste negativo - policy_names referenciando policy inexistente em var.policies
run "falha_policy_name_inexistente" {
  command = plan

  variables {
    policies = {}
    role_bindings = {
      "role-quebrada" = {
        role_name    = "role-quebrada"
        policy_names = ["policy-nao-declarada"]
      }
    }
  }

  expect_failures = [
    aws_iam_role_policy_attachment.custom
  ]
}

# Cenário 4: Teste negativo - ARN inválido em managed_policy_arns
run "falha_managed_policy_arn_invalido" {
  command = plan

  variables {
    role_bindings = {
      "role-arn-invalido" = {
        role_name           = "role-app"
        managed_policy_arns = ["ReadOnlyAccess"]
      }
    }
  }

  expect_failures = [
    var.role_bindings
  ]
}

# Cenário 5: Teste negativo - effect inválido em policies
run "falha_effect_invalido" {
  command = plan

  variables {
    policies = {
      "pol-invalida" = {
        statements = {
          "st1" = {
            effect    = "Grant"
            actions   = ["s3:GetObject"]
            resources = ["arn:aws:s3:::bucket/*"]
          }
        }
      }
    }
  }

  expect_failures = [
    var.policies
  ]
}
