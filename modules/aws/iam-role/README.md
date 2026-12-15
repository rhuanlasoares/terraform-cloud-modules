# AWS IAM Role Module

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Terraform module to provision one or more AWS IAM Roles with declarative Trust Policies (AWS services, cross-account AWS principals with optional `ExternalId`, OIDC providers such as GitHub Actions / EKS IRSA, and custom statements) plus optional EC2 Instance Profiles through a single `roles` map.

To attach AWS Managed Policies, reusable Customer Managed Policies, or granular ARN-scoped Inline Policies to these roles, compose this module with [modules/aws/iam](../iam/README.md) using the `names` output.

### Managed Resources

| Resource | Description | Creation |
| --- | --- | --- |
| `aws_iam_role` | Creates each IAM Role declared in `var.roles` with a generated `assume_role_policy`. | Required (per entry in `roles`) |
| `aws_iam_instance_profile` | Creates an Instance Profile attached to the role for EC2 workloads. | Conditional (`create_instance_profile = true`) |

### Tag Precedence

All resources supporting tags (`aws_iam_role` and `aws_iam_instance_profile`) receive merged tags in the following precedence order (lowest to highest):

1. `var.default_tags`
2. `roles.<role>.tags`
3. `Name` (automatically set to the resolved role name)

### Built-in Validations

The `roles` variable validates at plan time:
- Resolved role `name` matches AWS IAM naming rules (`^[a-zA-Z0-9+=,.@_-]{1,64}$`).
- `max_session_duration` is between `3600` (1 hour) and `43200` (12 hours).
- `path` starts and ends with `/`.
- `permissions_boundary` (when set) is a valid IAM policy ARN.
- Every role defines at least one trust source (`services`, `aws_principals`, `oidc`, or `custom_statements`).
- Every `oidc` entry provides a valid `oidc-provider` ARN and a non-empty `subjects` set.

### Usage

```hcl
module "iam_role" {
  source = "./modules/aws/iam-role"

  default_tags = {
    managed_by  = "terraform"
    environment = "prod"
  }

  roles = {
    "role-app-example" = {
      description = "Role for ECS workload and GitHub Actions deployment"

      trust = {
        services = ["ecs-tasks.amazonaws.com"]
        oidc = {
          "github-actions" = {
            provider_arn = "arn:aws:iam::123456789012:oidc-provider/token.actions.githubusercontent.com"
            audience     = "sts.amazonaws.com"
            subjects     = ["repo:my-org/my-repo:ref:refs/heads/main"]
          }
        }
      }
    }
  }
}
```

Ready-to-use examples:
- [examples/basic](examples/basic/main.tf) — EC2 IAM Role with Instance Profile.
- [examples/complete](examples/complete/main.tf) — ECS + OIDC GitHub Actions role with Permissions Boundary and a cross-account role with `ExternalId`.

### Requirements

| Name | Version |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/aws` | `~> 6.75.0` |

### Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `default_tags` | `map(string)` | `{}` | Default tags merged into all taggable AWS resources. |
| `roles` | `map(object(...))` | `{}` | Map of IAM Roles, declarative `trust` policies, and optional `create_instance_profile`. |

### Outputs

| Name | Description |
| --- | --- |
| `roles` | Full metadata map (`id`, `name`, `arn`, `unique_id`, `instance_profile_arn`, `instance_profile_name`) for each role. |
| `arns` | Map of each created IAM Role ARN. |
| `names` | Map of each created IAM Role name. |
| `instance_profile_arns` | Map of created Instance Profile ARNs (only for roles with `create_instance_profile = true`). |

### Tests

```bash
terraform -chdir=modules/aws/iam-role init -backend=false
terraform -chdir=modules/aws/iam-role test
```

---

<a id="pt-br"></a>

## Português

Módulo Terraform para provisionar uma ou mais AWS IAM Roles com Trust Policies declarativas (serviços AWS, principals cross-account com `ExternalId` opcional, provedores OIDC como GitHub Actions / EKS IRSA e statements customizados) e Instance Profiles opcionais para EC2 através de um único mapa (`roles`).

Para anexar AWS Managed Policies, Customer Managed Policies reutilizáveis ou Inline Policies granulares por ARN a essas roles, combine este módulo com [modules/aws/iam](../iam/README.md#pt-br) usando o output `names`.

### Recursos gerenciados

| Recurso | Descrição | Criação |
| --- | --- | --- |
| `aws_iam_role` | Cria cada IAM Role declarada em `var.roles` com `assume_role_policy` gerada automaticamente. | Obrigatório (por item em `roles`) |
| `aws_iam_instance_profile` | Cria um Instance Profile vinculado à Role para workloads EC2. | Condicional (`create_instance_profile = true`) |

### Precedência de tags

Todos os recursos com suporte a tags (`aws_iam_role` e `aws_iam_instance_profile`) recebem o merge nesta ordem de precedência (da menor para a maior):

1. `var.default_tags`
2. `roles.<role>.tags`
3. `Name` (definida automaticamente com o nome resolvido da Role)

### Validações integradas

A variável `roles` valida automaticamente em tempo de plano:
- O nome resolvido da Role segue o padrão da AWS (`^[a-zA-Z0-9+=,.@_-]{1,64}$`).
- `max_session_duration` está entre `3600` (1 hora) e `43200` (12 horas).
- `path` começa e termina com `/`.
- `permissions_boundary` (quando informado) é um ARN válido de IAM Policy.
- Toda Role define ao menos uma origem em `trust` (`services`, `aws_principals`, `oidc` ou `custom_statements`).
- Toda entrada `oidc` informa um ARN válido de `oidc-provider` e um conjunto `subjects` não vazio.

### Como usar

```hcl
module "iam_role" {
  source = "./modules/aws/iam-role"

  default_tags = {
    managed_by  = "terraform"
    environment = "prod"
  }

  roles = {
    "role-app-example" = {
      description = "Role para workload ECS e deploy via GitHub Actions"

      trust = {
        services = ["ecs-tasks.amazonaws.com"]
        oidc = {
          "github-actions" = {
            provider_arn = "arn:aws:iam::123456789012:oidc-provider/token.actions.githubusercontent.com"
            audience     = "sts.amazonaws.com"
            subjects     = ["repo:my-org/my-repo:ref:refs/heads/main"]
          }
        }
      }
    }
  }
}
```

Veja exemplos prontos em:
- [examples/basic](examples/basic/main.tf) — IAM Role para EC2 com Instance Profile.
- [examples/complete](examples/complete/main.tf) — Role ECS + OIDC GitHub Actions com Permissions Boundary e Role cross-account com `ExternalId`.

### Requisitos

| Nome | Versão |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/aws` | `~> 6.75.0` |

### Inputs

| Nome | Tipo | Padrão | Descrição |
| --- | --- | --- | --- |
| `default_tags` | `map(string)` | `{}` | Tags padrão mescladas em todos os recursos AWS que suportam tags. |
| `roles` | `map(object(...))` | `{}` | Mapa de IAM Roles, Trust Policies declarativas (`trust`) e `create_instance_profile` opcional. |

### Outputs

| Nome | Descrição |
| --- | --- |
| `roles` | Mapa completo (`id`, `name`, `arn`, `unique_id`, `instance_profile_arn`, `instance_profile_name`) de cada Role. |
| `arns` | Mapa com o ARN de cada IAM Role criada. |
| `names` | Mapa com o nome de cada IAM Role criada. |
| `instance_profile_arns` | Mapa com o ARN dos Instance Profiles criados (apenas roles com `create_instance_profile = true`). |

### Testes

```bash
terraform -chdir=modules/aws/iam-role init -backend=false
terraform -chdir=modules/aws/iam-role test
```
