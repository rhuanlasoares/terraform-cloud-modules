# GCP IAM Module

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Terraform module to manage additive Google Cloud (GCP) IAM permissions (`*_iam_member`) for any principal (`serviceAccount:`, `group:`, `user:`, `principalSet://`, etc.) across both **general scopes** (projects, folders) and **granular resource scopes** (Artifact Registry, Secret Manager, Cloud Storage, Pub/Sub, and Service Accounts) through a single principal-centric `iam_bindings` map.

Pairs seamlessly with [modules/gcp/service-account](../service-account/README.md): static composite `for_each` keys keep `member` out of resource keys, so `module.service_account.members["..."]` works cleanly on the very first `terraform plan`.

### Managed Resources

| Scope | Map Block | Resource | Creation |
| --- | --- | --- | --- |
| General | `projects` | `google_project_iam_member` | Optional |
| General | `folders` | `google_folder_iam_member` | Optional |
| Granular | `artifact_registry_repositories` | `google_artifact_registry_repository_iam_member` | Optional |
| Granular | `secret_manager_secrets` | `google_secret_manager_secret_iam_member` | Optional |
| Granular | `storage_buckets` | `google_storage_bucket_iam_member` | Optional |
| Granular | `pubsub_topics` | `google_pubsub_topic_iam_member` | Optional |
| Granular | `pubsub_subscriptions` | `google_pubsub_subscription_iam_member` | Optional |
| Granular | `service_accounts` | `google_service_account_iam_member` | Optional |

> **Additive by design:** All bindings use `*_iam_member` (never authoritative `*_iam_policy` or `*_iam_binding`), preventing accidental removal of existing permissions or Google-managed service agents. All scopes support optional IAM Conditions (`condition`).

### Built-in Validations

The `iam_bindings` variable validates at plan time:
- Every `member` uses a valid GCP IAM principal prefix (`serviceAccount:`, `user:`, `group:`, `domain:`, `principal://`, `principalSet://`, etc.).
- Every `roles` set across all scopes is non-empty and matches `roles/...`, `projects/<id>/roles/...`, or `organizations/<id>/roles/...`.
- Project-scoped granular resources (`artifact_registry_repositories`, `secret_manager_secrets`, `pubsub_topics`, `pubsub_subscriptions`) have either their own `project_id` or `default_project_id` set on the parent binding.
- Whenever `condition` is specified, both `title` and `expression` must be non-empty.

### Usage

```hcl
module "iam" {
  source = "./modules/gcp/iam"

  iam_bindings = {
    "sa-example" = {
      member             = module.service_account.members["sa-example"]
      default_project_id = "my-project-prod"

      projects = {
        "my-project-prod" = {
          roles = ["roles/logging.logWriter", "roles/monitoring.metricWriter"]
        }
        "my-project-shared" = {
          roles = ["roles/viewer"]
        }
      }

      artifact_registry_repositories = {
        "app-docker" = {
          location   = "southamerica-east1"
          repository = "app-docker"
          roles      = ["roles/artifactregistry.reader"]
        }
      }

      secret_manager_secrets = {
        "db-password" = {
          project_id = "my-project-shared"
          secret_id  = "prod-db-password"
          roles      = ["roles/secretmanager.secretAccessor"]
        }
      }
    }
  }
}
```

Ready-to-use examples:
- [examples/basic](examples/basic/main.tf) — Project-level roles plus granular Artifact Registry and Secret Manager access.
- [examples/complete](examples/complete/main.tf) — End-to-end composition with `modules/gcp/service-account`, cross-project bindings, IAM Conditions, and all granular scopes.

### Requirements

| Name | Version |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/google` | `~> 8.12.0` |

### Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `iam_bindings` | `map(object(...))` | `{}` | Principal-centric map of general (`projects`, `folders`) and granular (`artifact_registry_repositories`, `secret_manager_secrets`, `storage_buckets`, `pubsub_topics`, `pubsub_subscriptions`, `service_accounts`) IAM bindings. |

### Outputs

| Name | Description |
| --- | --- |
| `project_iam_members` | Map of project IAM member bindings applied. |
| `folder_iam_members` | Map of folder IAM member bindings applied. |
| `artifact_registry_iam_members` | Map of Artifact Registry repository IAM member bindings applied. |
| `secret_manager_iam_members` | Map of Secret Manager secret IAM member bindings applied. |
| `storage_bucket_iam_members` | Map of Cloud Storage bucket IAM member bindings applied. |
| `pubsub_topic_iam_members` | Map of Pub/Sub topic IAM member bindings applied. |
| `pubsub_subscription_iam_members` | Map of Pub/Sub subscription IAM member bindings applied. |
| `service_account_iam_members` | Map of Service Account IAM member bindings applied. |

### Tests

```bash
terraform -chdir=modules/gcp/iam init -backend=false
terraform -chdir=modules/gcp/iam test
```

---

<a id="pt-br"></a>

## Português

Módulo Terraform para gerenciar permissões IAM aditivas (`*_iam_member`) no Google Cloud (GCP) para qualquer principal (`serviceAccount:`, `group:`, `user:`, `principalSet://` etc.) em **escopos gerais** (projetos, pastas) e **escopos granulares** (Artifact Registry, Secret Manager, Cloud Storage, Pub/Sub e Service Accounts) através de um único mapa centrado na identidade (`iam_bindings`).

Integra-se diretamente com [modules/gcp/service-account](../service-account/README.md#pt-br): as chaves compostas de `for_each` são 100% estáticas (mantendo `member` apenas no valor), permitindo usar `module.service_account.members["..."]` sem erros já no primeiro `terraform plan`.

### Recursos gerenciados

| Escopo | Bloco no mapa | Recurso | Criação |
| --- | --- | --- | --- |
| Geral | `projects` | `google_project_iam_member` | Opcional |
| Geral | `folders` | `google_folder_iam_member` | Opcional |
| Granular | `artifact_registry_repositories` | `google_artifact_registry_repository_iam_member` | Opcional |
| Granular | `secret_manager_secrets` | `google_secret_manager_secret_iam_member` | Opcional |
| Granular | `storage_buckets` | `google_storage_bucket_iam_member` | Opcional |
| Granular | `pubsub_topics` | `google_pubsub_topic_iam_member` | Opcional |
| Granular | `pubsub_subscriptions` | `google_pubsub_subscription_iam_member` | Opcional |
| Granular | `service_accounts` | `google_service_account_iam_member` | Opcional |

> **Aditivo por padrão:** Todos os bindings usam `*_iam_member` (nunca `*_iam_policy` ou `*_iam_binding` autoritativos), evitando sobrescrever permissões existentes ou derrubar Service Agents gerenciados pelo Google. Todos os escopos suportam IAM Conditions (`condition`) opcionais.

### Validações integradas

A variável `iam_bindings` valida automaticamente em tempo de plano:
- Todo `member` usa um prefixo IAM válido do GCP (`serviceAccount:`, `user:`, `group:`, `domain:`, `principal://`, `principalSet://` etc.).
- Todo conjunto `roles` em qualquer escopo é não vazio e segue `roles/...`, `projects/<id>/roles/...` ou `organizations/<id>/roles/...`.
- Recursos granulares que exigem projeto (`artifact_registry_repositories`, `secret_manager_secrets`, `pubsub_topics`, `pubsub_subscriptions`) possuem `project_id` próprio ou `default_project_id` definido no binding pai.
- Quando `condition` é informada, `title` e `expression` não podem estar vazios.

### Como usar

```hcl
module "iam" {
  source = "./modules/gcp/iam"

  iam_bindings = {
    "sa-example" = {
      member             = module.service_account.members["sa-example"]
      default_project_id = "meu-projeto-prod"

      projects = {
        "meu-projeto-prod" = {
          roles = ["roles/logging.logWriter", "roles/monitoring.metricWriter"]
        }
        "meu-projeto-shared" = {
          roles = ["roles/viewer"]
        }
      }

      artifact_registry_repositories = {
        "app-docker" = {
          location   = "southamerica-east1"
          repository = "app-docker"
          roles      = ["roles/artifactregistry.reader"]
        }
      }

      secret_manager_secrets = {
        "db-password" = {
          project_id = "meu-projeto-shared"
          secret_id  = "prod-db-password"
          roles      = ["roles/secretmanager.secretAccessor"]
        }
      }
    }
  }
}
```

Veja exemplos prontos em:
- [examples/basic](examples/basic/main.tf) — Roles em projeto e acesso granular a Artifact Registry e Secret Manager.
- [examples/complete](examples/complete/main.tf) — Composição ponta a ponta com `modules/gcp/service-account`, permissões cross-project, IAM Conditions e todos os escopos granulares.

### Requisitos

| Nome | Versão |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/google` | `~> 8.12.0` |

### Inputs

| Nome | Tipo | Padrão | Descrição |
| --- | --- | --- | --- |
| `iam_bindings` | `map(object(...))` | `{}` | Mapa centrado na identidade com bindings gerais (`projects`, `folders`) e granulares (`artifact_registry_repositories`, `secret_manager_secrets`, `storage_buckets`, `pubsub_topics`, `pubsub_subscriptions`, `service_accounts`). |

### Outputs

| Nome | Descrição |
| --- | --- |
| `project_iam_members` | Mapa dos bindings IAM aplicados em projetos. |
| `folder_iam_members` | Mapa dos bindings IAM aplicados em pastas. |
| `artifact_registry_iam_members` | Mapa dos bindings IAM aplicados em repositórios do Artifact Registry. |
| `secret_manager_iam_members` | Mapa dos bindings IAM aplicados em secrets do Secret Manager. |
| `storage_bucket_iam_members` | Mapa dos bindings IAM aplicados em buckets do Cloud Storage. |
| `pubsub_topic_iam_members` | Mapa dos bindings IAM aplicados em tópicos do Pub/Sub. |
| `pubsub_subscription_iam_members` | Mapa dos bindings IAM aplicados em subscriptions do Pub/Sub. |
| `service_account_iam_members` | Mapa dos bindings IAM aplicados em Service Accounts. |

### Testes

```bash
terraform -chdir=modules/gcp/iam init -backend=false
terraform -chdir=modules/gcp/iam test
```
