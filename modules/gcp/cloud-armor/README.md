# GCP Cloud Armor Module

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Terraform module to provision Google Cloud Armor security policies (`google_compute_security_policy`) with OWASP preconfigured WAF rules, rate limiting/banning, IP CIDR rules, custom CEL rules, and Layer 7 DDoS Adaptive Protection through a single `security_policies` map.

### Managed Resources

| Resource | Description | Creation |
| --- | --- | --- |
| `google_compute_security_policy` | Creates each Cloud Armor security policy declared in `var.security_policies`. | Required (per entry in `security_policies`) |

### Built-in Validations

- Policy name follows GCP RFC1035 lowercase conventions.
- Rule priorities are unique and strictly lower than `2147483647` (reserved for the default rule).
- Validates sensitivity levels (`1–4`), `rate_based_ban` vs `throttle` options, CIDR counts per IP rule (`1–10`), and non-empty CEL expressions.

### Usage

See ready-to-use examples:
- [examples/basic](examples/basic/main.tf) — SQLi and XSS OWASP WAF protection.
- [examples/complete](examples/complete/main.tf) — Full production policy with Adaptive Protection, OWASP rules, rate limiting, IP blocks, and geo blocking.

### Requirements

| Name | Version |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/google` | `~> 8.12.0` |

### Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `security_policies` | `map(object(...))` | `{}` | Map of Cloud Armor security policies and their WAF/rate-limit/IP/CEL rules. |

### Outputs

| Name | Description |
| --- | --- |
| `security_policies` | Map with metadata (`id`, `name`, `self_link`, `fingerprint`) for each policy. |
| `ids` | Map of Cloud Armor policy IDs (attach to backend services in `modules/gcp/application-lb`). |
| `self_links` | Map of Cloud Armor policy `self_link` values. |

### Tests

```bash
terraform -chdir=modules/gcp/cloud-armor init -backend=false
terraform -chdir=modules/gcp/cloud-armor test
```

---

<a id="pt-br"></a>

## Português

Módulo Terraform para provisionar políticas de segurança do Google Cloud Armor (`google_compute_security_policy`) com regras WAF pré-configuradas (OWASP), Rate Limiting/banimento, filtros por CIDR de IP, expressões CEL customizadas e Adaptive Protection L7 DDoS através de um único mapa (`security_policies`).

### Recursos gerenciados

| Recurso | Descrição | Criação |
| --- | --- | --- |
| `google_compute_security_policy` | Cria cada política de segurança Cloud Armor declarada em `var.security_policies`. | Obrigatório (por item em `security_policies`) |

### Validações integradas

- O nome da política segue o padrão RFC1035 lowercase do GCP.
- Prioridades são únicas e menores que `2147483647` (reservada para a regra padrão).
- Valida `sensitivity_level` (`1–4`), regras `rate_based_ban` vs `throttle`, limite de CIDRs por regra IP (`1–10`) e expressões CEL não vazias.

### Como usar

Veja exemplos prontos em:
- [examples/basic](examples/basic/main.tf) — Proteção WAF básica contra SQLi e XSS.
- [examples/complete](examples/complete/main.tf) — Política completa com Adaptive Protection, regras OWASP, Rate Limiting, bloqueio por IP e geo-blocking.

### Requisitos

| Nome | Versão |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/google` | `~> 8.12.0` |

### Inputs

| Nome | Tipo | Padrão | Descrição |
| --- | --- | --- | --- |
| `security_policies` | `map(object(...))` | `{}` | Mapa de políticas Cloud Armor e suas regras WAF/rate-limit/IP/CEL. |

### Outputs

| Nome | Descrição |
| --- | --- |
| `security_policies` | Mapa completo (`id`, `name`, `self_link`, `fingerprint`) de cada política. |
| `ids` | Mapa com os IDs das políticas (pronto para anexar em backend services do `modules/gcp/application-lb`). |
| `self_links` | Mapa com os `self_link` de cada política. |

### Testes

```bash
terraform -chdir=modules/gcp/cloud-armor init -backend=false
terraform -chdir=modules/gcp/cloud-armor test
```
