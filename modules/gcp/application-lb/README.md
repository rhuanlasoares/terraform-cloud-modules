# GCP Application Load Balancer Module

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Terraform module to provision Serverless Network Endpoint Groups (`google_compute_region_network_endpoint_group`) for Cloud Run services along with **Global External Application Load Balancers** (`EXTERNAL_MANAGED` with Managed SSL, HTTP→HTTPS redirect, Cloud Armor WAF, optional CDN/IAP, and custom security headers) and optional **Regional Internal Application Load Balancers** (`INTERNAL_MANAGED`).

### Managed Resources

| Resource | Description | Creation |
| --- | --- | --- |
| `google_compute_region_network_endpoint_group` | Serverless NEG pointing to a Cloud Run service. | Optional (`serverless_negs`) |
| `google_compute_global_address` | Global Anycast IP for External ALB. | Conditional (`external_lbs.*.create_static_ip = true`) |
| `google_compute_managed_ssl_certificate` | Google-managed SSL certificate. | Conditional (`managed_ssl_domains` non-empty) |
| `google_compute_backend_service` | External managed backend service with Cloud Armor, headers, CDN, and optional IAP. | Required (per backend in `external_lbs`) |
| `google_compute_url_map` / `target_*_proxy` / `global_forwarding_rule` | HTTPS routing and optional HTTP→HTTPS 301 redirect. | Required (`external_lbs`) |
| `google_compute_region_backend_service` / `region_url_map` / `forwarding_rule` | Regional Internal Managed ALB resources (requires a `REGIONAL_MANAGED_PROXY` subnet). | Optional (`internal_lbs`) |

### Built-in Validations

- External LBs require at least one SSL certificate (`managed_ssl_domains` or `existing_certificate_ids`).
- Validates `default_backend_key`, `serverless_neg_key`/`serverless_neg_id` exclusivity, `host_rules`, and `path_matchers`.

### Usage

See ready-to-use examples:
- [examples/basic](examples/basic/main.tf) — Global External ALB with Serverless NEG, Managed SSL, Cloud Armor, and HTTP→HTTPS redirect.
- [examples/complete](examples/complete/main.tf) — External ALB for frontend Cloud Run with security headers + Regional Internal ALB for backend Cloud Run.

### Requirements

| Name | Version |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/google` | `~> 8.12.0` |

### Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `default_labels` | `map(string)` | `{}` | Default labels merged into labelable GCP resources (`global_address`, `forwarding_rule`). |
| `serverless_negs` | `map(object(...))` | `{}` | Map of Serverless NEGs targeting Cloud Run services. |
| `external_lbs` | `map(object(...))` | `{}` | Map of Global External Application Load Balancers. |
| `internal_lbs` | `map(object(...))` | `{}` | Map of Regional Internal Application Load Balancers. |

### Outputs

| Name | Description |
| --- | --- |
| `serverless_neg_ids` | Map of Serverless NEG IDs. |
| `external_lbs` | Metadata map (`ip_address`, `https_forwarding_id`, `url_map_id`) per External LB. |
| `external_ip_addresses` | Map of allocated static Anycast IP addresses. |
| `internal_lbs` | Metadata map (`id`, `ip_address`, `url_map_id`) per Internal LB. |

### Tests

```bash
terraform -chdir=modules/gcp/application-lb init -backend=false
terraform -chdir=modules/gcp/application-lb test
```

---

<a id="pt-br"></a>

## Português

Módulo Terraform para provisionar Serverless Network Endpoint Groups (`google_compute_region_network_endpoint_group`) para serviços Cloud Run juntamente com **Global External Application Load Balancers** (`EXTERNAL_MANAGED` com Managed SSL, redirect HTTP→HTTPS, Cloud Armor WAF, CDN/IAP opcionais e security headers) e **Regional Internal Application Load Balancers** (`INTERNAL_MANAGED`) opcionais.

### Recursos gerenciados

| Recurso | Descrição | Criação |
| --- | --- | --- |
| `google_compute_region_network_endpoint_group` | Serverless NEG apontando para um serviço Cloud Run. | Opcional (`serverless_negs`) |
| `google_compute_global_address` | IP Anycast estático para o External ALB. | Condicional (`external_lbs.*.create_static_ip = true`) |
| `google_compute_managed_ssl_certificate` | Certificado SSL gerenciado pelo Google. | Condicional (`managed_ssl_domains` não vazio) |
| `google_compute_backend_service` | Backend service externo com Cloud Armor, headers, CDN e IAP opcional. | Obrigatório (por backend em `external_lbs`) |
| `google_compute_url_map` / `target_*_proxy` / `global_forwarding_rule` | Roteamento HTTPS e redirect HTTP→HTTPS 301 opcional. | Obrigatório (`external_lbs`) |
| `google_compute_region_backend_service` / `region_url_map` / `forwarding_rule` | Recursos de Internal Managed ALB regional (requer subnet `REGIONAL_MANAGED_PROXY`). | Opcional (`internal_lbs`) |

### Validações integradas

- External LBs exigem ao menos um certificado SSL (`managed_ssl_domains` ou `existing_certificate_ids`).
- Valida `default_backend_key`, exclusividade entre `serverless_neg_key`/`serverless_neg_id`, `host_rules` e `path_matchers`.

### Como usar

Veja exemplos prontos em:
- [examples/basic](examples/basic/main.tf) — Global External ALB com Serverless NEG, Managed SSL, Cloud Armor e redirect HTTP→HTTPS.
- [examples/complete](examples/complete/main.tf) — External ALB para frontend Cloud Run com headers de segurança + Internal ALB regional para backend Cloud Run.

### Requisitos

| Nome | Versão |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/google` | `~> 8.12.0` |

### Inputs

| Nome | Tipo | Padrão | Descrição |
| --- | --- | --- | --- |
| `default_labels` | `map(string)` | `{}` | Labels padrão mescladas nos recursos com suporte a labels (`global_address`, `forwarding_rule`). |
| `serverless_negs` | `map(object(...))` | `{}` | Mapa de Serverless NEGs apontando para serviços Cloud Run. |
| `external_lbs` | `map(object(...))` | `{}` | Mapa de Global External Application Load Balancers. |
| `internal_lbs` | `map(object(...))` | `{}` | Mapa de Regional Internal Application Load Balancers. |

### Outputs

| Nome | Descrição |
| --- | --- |
| `serverless_neg_ids` | Mapa com os IDs dos Serverless NEGs criados. |
| `external_lbs` | Mapa com metadados (`ip_address`, `https_forwarding_id`, `url_map_id`) de cada External LB. |
| `external_ip_addresses` | Mapa com os IPs Anycast estáticos alocados. |
| `internal_lbs` | Mapa com metadados (`id`, `ip_address`, `url_map_id`) de cada Internal LB. |

### Testes

```bash
terraform -chdir=modules/gcp/application-lb init -backend=false
terraform -chdir=modules/gcp/application-lb test
```
