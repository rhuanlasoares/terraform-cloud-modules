# AWS IAM Module

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Terraform module to manage AWS Identity-based IAM policies and additive attachments through declarative maps:
- Reusable **Customer Managed Policies** (`var.policies`) with typed statements (no manual JSON).
- Role-centric bindings (`var.role_bindings`) combining AWS Managed Policies, Customer Managed Policies declared in `var.policies`, and granular ARN-scoped Inline Policies.
- Group-centric bindings (`var.group_bindings`) with the same capabilities.

Pairs seamlessly with [modules/aws/iam-role](../iam-role/README.md): static composite `for_each` keys keep `role_name` out of resource keys, so `module.iam_role.names["..."]` works cleanly on the very first `terraform plan`.

### Managed Resources

| Resource | Description | Creation |
| --- | --- | --- |
| `aws_iam_policy` | Creates reusable Customer Managed Policies from typed statements. | Optional (`var.policies`) |
| `aws_iam_role_policy_attachment` | Additively attaches AWS Managed Policies (`managed_policy_arns`) and Customer Policies (`policy_names`) to IAM Roles. | Optional (`var.role_bindings`) |
| `aws_iam_role_policy` | Creates dedicated granular Inline Policies directly on an IAM Role. | Optional (`var.role_bindings.*.inline_policies`) |
| `aws_iam_group_policy_attachment` | Additively attaches AWS Managed Policies and Customer Policies to IAM Groups. | Optional (`var.group_bindings`) |
| `aws_iam_group_policy` | Creates dedicated granular Inline Policies directly on an IAM Group. | Optional (`var.group_bindings.*.inline_policies`) |

> **Additive & Identity-based by design:** Uses `aws_iam_role_policy_attachment` / `aws_iam_group_policy_attachment` (never authoritative `aws_iam_policy_attachment`). Static access keys (`aws_iam_access_key`) are intentionally excluded. Resource-based policies (S3, KMS, SQS, ECR) are authoritative per resource and should be managed alongside their respective resource modules.

### Tag Precedence

`aws_iam_policy` receives merged tags in the following precedence order (lowest to highest):

1. `var.default_tags`
2. `policies.<policy>.tags`
3. `Name` (automatically set to the resolved policy name)

### Built-in Validations

Validations enforced at plan time:
- Every policy name matches AWS IAM policy naming rules (`^[a-zA-Z0-9+=,.@_-]{1,128}$`) and `path` starts and ends with `/`.
- Every policy and inline policy defines at least one statement with `effect` in `["Allow", "Deny"]`, non-empty `actions`, non-empty `resources`, and valid `conditions`.
- Every `managed_policy_arns` entry is a valid IAM policy ARN.
- Every `policy_names` entry in `role_bindings` and `group_bindings` must reference a key declared in `var.policies` (verified via resource `precondition`).

### Usage

```hcl
module "iam" {
  source = "./modules/aws/iam"

  default_tags = {
    managed_by  = "terraform"
    environment = "prod"
  }

  policies = {
    "ecr-pull-app-docker" = {
      description = "Allow pulling images from the app-docker ECR repository"
      statements = {
        "ecr-auth" = {
          actions   = ["ecr:GetAuthorizationToken"]
          resources = ["*"]
        }
        "ecr-pull" = {
          actions   = ["ecr:BatchCheckLayerAvailability", "ecr:GetDownloadUrlForLayer", "ecr:BatchGetImage"]
          resources = ["arn:aws:ecr:us-east-1:123456789012:repository/app-docker"]
        }
      }
    }
  }

  role_bindings = {
    "role-app-example" = {
      role_name           = module.iam_role.names["role-app-example"]
      managed_policy_arns = ["arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"]
      policy_names        = ["ecr-pull-app-docker"]

      inline_policies = {
        "secret-db-password" = {
          statements = {
            "read-secret" = {
              actions   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
              resources = ["arn:aws:secretsmanager:us-east-1:999999999999:secret:prod/db-password-*"]
            }
          }
        }
      }
    }
  }
}
```

Ready-to-use examples:
- [examples/basic](examples/basic/main.tf) — Customer Managed Policy for ECR plus AWS Managed Policy attached to an existing Role.
- [examples/complete](examples/complete/main.tf) — End-to-end composition with `modules/aws/iam-role`, Customer Policies, granular Inline Policies with Conditions, and Group bindings.

### Requirements

| Name | Version |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/aws` | `~> 6.75.0` |

### Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `default_tags` | `map(string)` | `{}` | Default tags merged into `aws_iam_policy` resources. |
| `policies` | `map(object(...))` | `{}` | Map of reusable Customer Managed Policies with typed `statements`. |
| `role_bindings` | `map(object(...))` | `{}` | Role-centric map of `managed_policy_arns`, `policy_names`, and `inline_policies`. |
| `group_bindings` | `map(object(...))` | `{}` | Group-centric map of `managed_policy_arns`, `policy_names`, and `inline_policies`. |

### Outputs

| Name | Description |
| --- | --- |
| `policy_arns` | Map of each created Customer Managed Policy ARN. |
| `policy_ids` | Map of each created Customer Managed Policy ID. |
| `role_policy_attachments` | Consolidated map of managed and custom policy attachments applied to Roles. |
| `group_policy_attachments` | Consolidated map of managed and custom policy attachments applied to Groups. |

### Tests

```bash
terraform -chdir=modules/aws/iam init -backend=false
terraform -chdir=modules/aws/iam test
```

---

<a id="pt-br"></a>

## Português

Módulo Terraform para gerenciar políticas IAM baseadas em identidade (Identity-based) e attachments aditivos na AWS através de mapas declarativos:
- **Customer Managed Policies** reutilizáveis (`var.policies`) com statements tipados (sem escrever JSON na mão).
- Bindings centrados em Roles (`var.role_bindings`) combinando AWS Managed Policies, Customer Managed Policies declaradas em `var.policies` e Inline Policies granulares por ARN.
- Bindings centrados em Groups (`var.group_bindings`) com as mesmas capacidades.

Integra-se diretamente com [modules/aws/iam-role](../iam-role/README.md#pt-br): as chaves compostas de `for_each` são 100% estáticas (mantendo `role_name` apenas no valor), permitindo usar `module.iam_role.names["..."]` sem erros já no primeiro `terraform plan`.

### Recursos gerenciados

| Recurso | Descrição | Criação |
| --- | --- | --- |
| `aws_iam_policy` | Cria Customer Managed Policies reutilizáveis a partir de statements tipados. | Opcional (`var.policies`) |
| `aws_iam_role_policy_attachment` | Anexa de forma aditiva AWS Managed Policies (`managed_policy_arns`) e Customer Policies (`policy_names`) a IAM Roles. | Opcional (`var.role_bindings`) |
| `aws_iam_role_policy` | Cria Inline Policies granulares dedicadas diretamente em uma IAM Role. | Opcional (`var.role_bindings.*.inline_policies`) |
| `aws_iam_group_policy_attachment` | Anexa de forma aditiva AWS Managed Policies e Customer Policies a IAM Groups. | Opcional (`var.group_bindings`) |
| `aws_iam_group_policy` | Cria Inline Policies granulares dedicadas diretamente em um IAM Group. | Opcional (`var.group_bindings.*.inline_policies`) |

> **Aditivo e Identity-based por padrão:** Usa `aws_iam_role_policy_attachment` / `aws_iam_group_policy_attachment` (nunca o `aws_iam_policy_attachment` autoritativo). Chaves de acesso estáticas (`aws_iam_access_key`) não são criadas intencionalmente. Resource-based Policies (S3, KMS, SQS, ECR) são autoritativas por recurso e devem ser gerenciadas junto aos respectivos módulos de recurso.

### Precedência de tags

`aws_iam_policy` recebe o merge de tags nesta ordem de precedência (da menor para a maior):

1. `var.default_tags`
2. `policies.<policy>.tags`
3. `Name` (definida automaticamente com o nome resolvido da policy)

### Validações integradas

Validações aplicadas em tempo de plano:
- Todo nome de policy segue as regras da AWS (`^[a-zA-Z0-9+=,.@_-]{1,128}$`) e `path` começa e termina com `/`.
- Toda policy e inline policy possui ao menos um statement com `effect` em `["Allow", "Deny"]`, `actions` e `resources` não vazios e `conditions` válidas.
- Toda entrada em `managed_policy_arns` é um ARN válido de IAM Policy.
- Toda entrada em `policy_names` (`role_bindings` e `group_bindings`) deve referenciar uma chave declarada em `var.policies` (validado via `precondition`).

### Como usar

```hcl
module "iam" {
  source = "./modules/aws/iam"

  default_tags = {
    managed_by  = "terraform"
    environment = "prod"
  }

  policies = {
    "ecr-pull-app-docker" = {
      description = "Permite pull apenas do repositório app-docker no ECR"
      statements = {
        "ecr-auth" = {
          actions   = ["ecr:GetAuthorizationToken"]
          resources = ["*"]
        }
        "ecr-pull" = {
          actions   = ["ecr:BatchCheckLayerAvailability", "ecr:GetDownloadUrlForLayer", "ecr:BatchGetImage"]
          resources = ["arn:aws:ecr:us-east-1:123456789012:repository/app-docker"]
        }
      }
    }
  }

  role_bindings = {
    "role-app-example" = {
      role_name           = module.iam_role.names["role-app-example"]
      managed_policy_arns = ["arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"]
      policy_names        = ["ecr-pull-app-docker"]

      inline_policies = {
        "secret-db-password" = {
          statements = {
            "read-secret" = {
              actions   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
              resources = ["arn:aws:secretsmanager:us-east-1:999999999999:secret:prod/db-password-*"]
            }
          }
        }
      }
    }
  }
}
```

Veja exemplos prontos em:
- [examples/basic](examples/basic/main.tf) — Customer Managed Policy para ECR e AWS Managed Policy anexadas a uma Role existente.
- [examples/complete](examples/complete/main.tf) — Composição ponta a ponta com `modules/aws/iam-role`, Customer Policies, Inline Policies granulares com Conditions e Group bindings.

### Requisitos

| Nome | Versão |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/aws` | `~> 6.75.0` |

### Inputs

| Nome | Tipo | Padrão | Descrição |
| --- | --- | --- | --- |
| `default_tags` | `map(string)` | `{}` | Tags padrão mescladas nos recursos `aws_iam_policy`. |
| `policies` | `map(object(...))` | `{}` | Mapa de Customer Managed Policies reutilizáveis com `statements` tipados. |
| `role_bindings` | `map(object(...))` | `{}` | Mapa centrado em Roles com `managed_policy_arns`, `policy_names` e `inline_policies`. |
| `group_bindings` | `map(object(...))` | `{}` | Mapa centrado em Groups com `managed_policy_arns`, `policy_names` e `inline_policies`. |

### Outputs

| Nome | Descrição |
| --- | --- |
| `policy_arns` | Mapa com o ARN de cada Customer Managed Policy criada. |
| `policy_ids` | Mapa com o ID de cada Customer Managed Policy criada. |
| `role_policy_attachments` | Mapa consolidado dos attachments managed e custom aplicados a Roles. |
| `group_policy_attachments` | Mapa consolidado dos attachments managed e custom aplicados a Groups. |

### Testes

```bash
terraform -chdir=modules/aws/iam init -backend=false
terraform -chdir=modules/aws/iam test
```
