# GCP Cloud Run Module

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Terraform module to provision Google Cloud Run v2 services (`google_cloud_run_v2_service`) with Direct VPC Egress, Secret Manager references, health probes, and additive IAM invoker bindings (`google_cloud_run_v2_service_iam_member`) through a single `services` map.

Every service enforces an explicit `exposure` flag (`"backend"` or `"frontend"`):
- **`exposure = "backend"`**: Defaults to `INGRESS_TRAFFIC_INTERNAL_ONLY` (can also use `INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER` behind an Internal ALB), forbids `invoker_iam_disabled = true` and `allUsers`/`allAuthenticatedUsers`, ensuring strict Zero Trust IAM invocation.
- **`exposure = "frontend"`**: Defaults to `INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER`, `default_uri_disabled = true`, and `invoker_iam_disabled = true` (avoiding `allUsers` Org Policy conflicts while keeping direct internet access blocked so all traffic flows exclusively through the Global External Application Load Balancer + Cloud Armor).

### Managed Resources

| Resource | Description | Creation |
| --- | --- | --- |
| `google_cloud_run_v2_service` | Creates each Cloud Run v2 service with containers, Direct VPC Egress, probes, and scaling. | Required (per entry in `services`) |
| `google_cloud_run_v2_service_iam_member` | Grants additive IAM roles (e.g. `roles/run.invoker`) on the service. | Optional (`iam_invokers`) |

### Built-in Validations

- `exposure` must be `"backend"` or `"frontend"`.
- `INGRESS_TRAFFIC_ALL` is blocked at plan time for all services.
- `backend` services only accept `INGRESS_TRAFFIC_INTERNAL_ONLY` or `INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER`, forbid `invoker_iam_disabled = true`, and forbid `allUsers`/`allAuthenticatedUsers`.
- `frontend` services require `INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER`.
- `vpc_access` prevents mixing Direct VPC Egress (`network` + `subnetwork`) with legacy `connector`.

### Usage

See ready-to-use examples:
- [examples/basic](examples/basic/main.tf) — Internal backend Cloud Run service with explicit IAM invoker.
- [examples/complete](examples/complete/main.tf) — Internal backend with Direct VPC Egress + Secret Manager, paired with a Load-Balancer-protected frontend service.

### Requirements

| Name | Version |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/google` | `~> 8.12.0` |

### Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `default_labels` | `map(string)` | `{}` | Default labels merged into all labelable GCP resources. |
| `services` | `map(object(...))` | `{}` | Map of Cloud Run v2 services with `exposure`, containers, Direct VPC Egress, and IAM invokers. |

### Outputs

| Name | Description |
| --- | --- |
| `services` | Full metadata map (`id`, `name`, `location`, `project`, `uri`, `exposure`) ready for Serverless NEGs. |
| `ids` | Map of Cloud Run service IDs. |
| `names` | Map of Cloud Run service names. |
| `uris` | Map of Cloud Run service URIs. |

### Tests

```bash
terraform -chdir=modules/gcp/cloud-run init -backend=false
terraform -chdir=modules/gcp/cloud-run test
```

---

<a id="pt-br"></a>

## Português

Módulo Terraform para provisionar serviços Cloud Run v2 (`google_cloud_run_v2_service`) no GCP com Direct VPC Egress, referências ao Secret Manager, health probes e permissões IAM aditivas de invocação (`google_cloud_run_v2_service_iam_member`) através de um único mapa (`services`).

Todo serviço exige a flag `exposure` (`"backend"` ou `"frontend"`):
- **`exposure = "backend"`**: Padrão `INGRESS_TRAFFIC_INTERNAL_ONLY` (aceitando `INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER` quando atrás de ILB), proíbe `invoker_iam_disabled = true` e bloqueia `allUsers`/`allAuthenticatedUsers`, garantindo invocação autenticada via IAM (Zero Trust).
- **`exposure = "frontend"`**: Padrão `INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER`, `default_uri_disabled = true` e `invoker_iam_disabled = true` (evitando bloqueios de Org Policy sobre `allUsers`, enquanto mantém acesso direto pela internet bloqueado para que todo tráfego passe pelo Global External Application Load Balancer + Cloud Armor).

### Recursos gerenciados

| Recurso | Descrição | Criação |
| --- | --- | --- |
| `google_cloud_run_v2_service` | Cria cada serviço Cloud Run v2 com containers, Direct VPC Egress, probes e scaling. | Obrigatório (por item em `services`) |
| `google_cloud_run_v2_service_iam_member` | Concede roles IAM aditivas (ex.: `roles/run.invoker`) sobre o serviço. | Opcional (`iam_invokers`) |

### Validações integradas

- `exposure` aceita apenas `"backend"` ou `"frontend"`.
- `INGRESS_TRAFFIC_ALL` é bloqueado em tempo de plano para todos os serviços.
- Serviços `backend` aceitam apenas `INGRESS_TRAFFIC_INTERNAL_ONLY` ou `INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER`, proíbem `invoker_iam_disabled = true` e bloqueiam `allUsers`/`allAuthenticatedUsers`.
- Serviços `frontend` exigem `INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER`.
- `vpc_access` impede misturar Direct VPC Egress (`network` + `subnetwork`) com `connector` legado.

### Como usar

Veja exemplos prontos em:
- [examples/basic](examples/basic/main.tf) — Serviço backend interno básico com invoker IAM explícito.
- [examples/complete](examples/complete/main.tf) — Backend interno com Direct VPC Egress + Secret Manager e frontend isolado para exposição via Load Balancer.

### Requisitos

| Nome | Versão |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/google` | `~> 8.12.0` |

### Inputs

| Nome | Tipo | Padrão | Descrição |
| --- | --- | --- | --- |
| `default_labels` | `map(string)` | `{}` | Labels padrão mescladas nos recursos GCP com suporte a labels. |
| `services` | `map(object(...))` | `{}` | Mapa de serviços Cloud Run v2 com `exposure`, containers, Direct VPC Egress e IAM invokers. |

### Outputs

| Nome | Descrição |
| --- | --- |
| `services` | Mapa completo (`id`, `name`, `location`, `project`, `uri`, `exposure`) pronto para uso em Serverless NEGs. |
| `ids` | Mapa com o ID de cada serviço Cloud Run criado. |
| `names` | Mapa com o nome de cada serviço Cloud Run criado. |
| `uris` | Mapa com a URI de cada serviço Cloud Run criado. |

### Testes

```bash
terraform -chdir=modules/gcp/cloud-run init -backend=false
terraform -chdir=modules/gcp/cloud-run test
```
