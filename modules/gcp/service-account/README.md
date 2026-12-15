# GCP Service Account Module

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Terraform module to provision one or more Google Cloud (GCP) Service Accounts and manage additive IAM permissions **on each Service Account itself** (such as Workload Identity Federation and impersonation) through a single `service_accounts` map.

To grant permissions **to** these Service Accounts on projects, folders, or granular resources (Artifact Registry, Secret Manager, Cloud Storage, Pub/Sub, etc.), compose this module with [modules/gcp/iam](../iam/README.md) using the `members` output.

### Managed Resources

| Resource | Description | Creation |
| --- | --- | --- |
| `google_service_account` | Creates each Service Account declared in `var.service_accounts`. | Required (per entry in `service_accounts`) |
| `google_service_account_iam_member` | Grants additive IAM roles *on* the Service Account itself (with optional IAM Condition). | Optional (`iam_members`) |

> **Security Note:** Static JSON keys (`google_service_account_key`) are intentionally not managed by this module to avoid storing long-lived credentials in Terraform state. Prefer Workload Identity Federation or Service Account Impersonation via `iam_members`.

### Built-in Validations

The `service_accounts` variable validates at plan time:
- Resolved `account_id` (`account_id` if provided, otherwise the map key) matches GCP's naming rule (`^[a-z][-a-z0-9]{4,28}[a-z0-9]$`, 6–30 characters).
- `display_name` is at most 100 characters and `description` is at most 256 characters.
- Every `iam_members.*.member` starts with a valid GCP IAM principal prefix (`serviceAccount:`, `user:`, `group:`, `domain:`, `principal://`, `principalSet://`, etc.).
- Every `iam_members.*.roles` set is non-empty and matches `roles/...`, `projects/<id>/roles/...`, or `organizations/<id>/roles/...`.
- When `condition` is specified, both `title` and `expression` must be non-empty.

### Usage

```hcl
module "service_account" {
  source = "./modules/gcp/service-account"

  service_accounts = {
    "sa-example" = {
      project_id   = "my-gcp-project"
      display_name = "Example App Service Account"
      description  = "Service Account used by the example workload"

      iam_members = {
        "github-actions" = {
          member = "principalSet://iam.googleapis.com/projects/123456/locations/global/workloadIdentityPools/github/attribute.repository/org/repo"
          roles  = ["roles/iam.workloadIdentityUser"]
        }
      }
    }
  }
}
```

Ready-to-use examples:
- [examples/basic](examples/basic/main.tf) — Minimal Service Account creation.
- [examples/complete](examples/complete/main.tf) — Multi-project Service Accounts with Workload Identity Federation and conditional impersonation.

### Requirements

| Name | Version |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/google` | `~> 8.12.0` |

### Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `service_accounts` | `map(object(...))` | `{}` | Map of GCP Service Accounts and optional IAM members on each SA (`iam_members`). |

### Outputs

| Name | Description |
| --- | --- |
| `service_accounts` | Map with full metadata (`id`, `name`, `email`, `unique_id`, `member`) for each Service Account. |
| `emails` | Map of each created Service Account email. |
| `members` | Map of each created Service Account IAM member string (`serviceAccount:<email>`). |
| `names` | Map of each created Service Account full resource name (`projects/<project>/serviceAccounts/<email>`). |

### Tests

```bash
terraform -chdir=modules/gcp/service-account init -backend=false
terraform -chdir=modules/gcp/service-account test
```

---

<a id="pt-br"></a>

## Português

Módulo Terraform para provisionar uma ou mais Service Accounts no Google Cloud (GCP) e gerenciar permissões IAM aditivas **sobre a própria Service Account** (como Workload Identity Federation e impersonation) através de um único mapa (`service_accounts`).

Para conceder permissões **para** essas Service Accounts em projetos, pastas ou recursos granulares (Artifact Registry, Secret Manager, Cloud Storage, Pub/Sub etc.), combine este módulo com [modules/gcp/iam](../iam/README.md#pt-br) usando o output `members`.

### Recursos gerenciados

| Recurso | Descrição | Criação |
| --- | --- | --- |
| `google_service_account` | Cria cada Service Account declarada em `var.service_accounts`. | Obrigatório (por item em `service_accounts`) |
| `google_service_account_iam_member` | Concede roles IAM aditivas *sobre* a própria Service Account (com suporte opcional a IAM Condition). | Opcional (`iam_members`) |

> **Nota de segurança:** Chaves JSON estáticas (`google_service_account_key`) não são criadas intencionalmente por este módulo para evitar credenciais permanentes no state do Terraform. Prefira Workload Identity Federation ou Impersonation via `iam_members`.

### Validações integradas

A variável `service_accounts` valida automaticamente em tempo de plano:
- O `account_id` resolvido (`account_id` se informado, ou a chave do mapa) segue a regra oficial do GCP (`^[a-z][-a-z0-9]{4,28}[a-z0-9]$`, 6 a 30 caracteres).
- `display_name` possui no máximo 100 caracteres e `description` no máximo 256 caracteres.
- Todo `iam_members.*.member` utiliza um prefixo IAM válido do GCP (`serviceAccount:`, `user:`, `group:`, `domain:`, `principal://`, `principalSet://` etc.).
- Todo conjunto `iam_members.*.roles` é não vazio e segue `roles/...`, `projects/<id>/roles/...` ou `organizations/<id>/roles/...`.
- Quando `condition` é informada, `title` e `expression` não podem estar vazios.

### Como usar

```hcl
module "service_account" {
  source = "./modules/gcp/service-account"

  service_accounts = {
    "sa-example" = {
      project_id   = "meu-projeto-gcp"
      display_name = "Example App Service Account"
      description  = "Service Account usada pelo workload example"

      iam_members = {
        "github-actions" = {
          member = "principalSet://iam.googleapis.com/projects/123456/locations/global/workloadIdentityPools/github/attribute.repository/org/repo"
          roles  = ["roles/iam.workloadIdentityUser"]
        }
      }
    }
  }
}
```

Veja exemplos prontos em:
- [examples/basic](examples/basic/main.tf) — Criação básica de Service Account.
- [examples/complete](examples/complete/main.tf) — Service Accounts multi-projeto com Workload Identity Federation e impersonation condicional.

### Requisitos

| Nome | Versão |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/google` | `~> 8.12.0` |

### Inputs

| Nome | Tipo | Padrão | Descrição |
| --- | --- | --- | --- |
| `service_accounts` | `map(object(...))` | `{}` | Mapa de Service Accounts GCP e permissões IAM opcionais sobre cada SA (`iam_members`). |

### Outputs

| Nome | Descrição |
| --- | --- |
| `service_accounts` | Mapa completo (`id`, `name`, `email`, `unique_id`, `member`) de cada Service Account criada. |
| `emails` | Mapa com o e-mail de cada Service Account criada. |
| `members` | Mapa com o identificador IAM (`serviceAccount:<email>`) de cada Service Account criada. |
| `names` | Mapa com o resource name (`projects/<project>/serviceAccounts/<email>`) de cada Service Account criada. |

### Testes

```bash
terraform -chdir=modules/gcp/service-account init -backend=false
terraform -chdir=modules/gcp/service-account test
```
