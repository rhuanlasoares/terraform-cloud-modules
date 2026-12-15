# GCP Firewall Module

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Terraform module to provision one or more Google Cloud VPC Firewall Rules (`google_compute_firewall`) declaratively through a single `firewalls` map.

Designed to work seamlessly alongside [modules/gcp/network](../network/README.md) and [modules/gcp/cloud-run](../cloud-run/README.md) when isolating internal workloads using Direct VPC Egress tags/service accounts or regional managed proxy subnets.

### Managed Resources

| Resource | Description | Creation |
| --- | --- | --- |
| `google_compute_firewall` | Creates each VPC Firewall rule declared in `var.firewalls` (`INGRESS` or `EGRESS`, `allow` or `deny`, optional `log_config`). | Required (per entry in `firewalls`) |

### Built-in Validations

The `firewalls` variable validates at plan time:
- Resolved rule name follows GCP RFC1035 lowercase rules (`^[a-z]([-a-z0-9]{0,61}[a-z0-9])?$`).
- `direction` is `INGRESS` or `EGRESS` and `priority` is between `0` and `65535`.
- Every rule defines either `allow` or `deny` (mutually exclusive, non-empty).
- `INGRESS` rules require `source_ranges`, `source_tags`, or `source_service_accounts` (without `destination_ranges`); `EGRESS` rules require `destination_ranges` (without source attributes).
- Tags and Service Accounts are not mixed on the same source or target side.

### Usage

```hcl
module "firewall" {
  source = "./modules/gcp/firewall"

  firewalls = {
    "allow-cloudrun-to-redis" = {
      project_id  = "my-gcp-project"
      network     = module.network.vpc_ids["vpc-prod"]
      direction   = "INGRESS"
      source_tags = ["cloud-run-app"]
      target_tags = ["redis-internal"]
      allow       = [{ protocol = "tcp", ports = ["6379"] }]
    }
  }
}
```

Ready-to-use examples:
- [examples/basic](examples/basic/main.tf) — Load balancer health-check ingress rule.
- [examples/complete](examples/complete/main.tf) — Direct VPC Egress, Proxy-Only Subnet, and strict Egress deny rules.

### Requirements

| Name | Version |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/google` | `~> 8.12.0` |

### Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `firewalls` | `map(object(...))` | `{}` | Map of VPC Firewall Rules in GCP. |

### Outputs

| Name | Description |
| --- | --- |
| `firewalls` | Map with metadata (`id`, `name`, `self_link`) for each Firewall rule. |
| `ids` | Map of each created Firewall rule ID. |

### Tests

```bash
terraform -chdir=modules/gcp/firewall init -backend=false
terraform -chdir=modules/gcp/firewall test
```

---

<a id="pt-br"></a>

## Português

Módulo Terraform para provisionar uma ou mais regras de Cloud Firewall na VPC do Google Cloud (`google_compute_firewall`) de forma declarativa através de um único mapa (`firewalls`).

Projetado para compor com [modules/gcp/network](../network/README.md#pt-br) e [modules/gcp/cloud-run](../cloud-run/README.md#pt-br) no isolamento de workloads internos via Direct VPC Egress ou subnets proxy-only.

### Recursos gerenciados

| Recurso | Descrição | Criação |
| --- | --- | --- |
| `google_compute_firewall` | Cria cada regra de Firewall VPC declarada em `var.firewalls` (`INGRESS` ou `EGRESS`, `allow` ou `deny`, `log_config` opcional). | Obrigatório (por item em `firewalls`) |

### Validações integradas

A variável `firewalls` valida em tempo de plano:
- O nome resolvido segue o padrão RFC1035 do GCP (`^[a-z]([-a-z0-9]{0,61}[a-z0-9])?$`).
- `direction` é `INGRESS` ou `EGRESS` e `priority` está entre `0` e `65535`.
- Toda regra define exclusivamente `allow` ou `deny` (não vazios).
- Regras `INGRESS` exigem `source_ranges`, `source_tags` ou `source_service_accounts` (sem `destination_ranges`); regras `EGRESS` exigem `destination_ranges` (sem origens).
- Tags e Service Accounts não são misturadas na mesma origem ou destino.

### Como usar

```hcl
module "firewall" {
  source = "./modules/gcp/firewall"

  firewalls = {
    "allow-cloudrun-to-redis" = {
      project_id  = "meu-projeto-gcp"
      network     = module.network.vpc_ids["vpc-prod"]
      direction   = "INGRESS"
      source_tags = ["cloud-run-app"]
      target_tags = ["redis-internal"]
      allow       = [{ protocol = "tcp", ports = ["6379"] }]
    }
  }
}
```

Veja exemplos prontos em:
- [examples/basic](examples/basic/main.tf) — Regra de ingress para health checks de Load Balancer.
- [examples/complete](examples/complete/main.tf) — Regras para Direct VPC Egress, Proxy-Only Subnet e bloqueio restritivo de Egress.

### Requisitos

| Nome | Versão |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/google` | `~> 8.12.0` |

### Inputs

| Nome | Tipo | Padrão | Descrição |
| --- | --- | --- | --- |
| `firewalls` | `map(object(...))` | `{}` | Mapa de regras de Firewall VPC no GCP. |

### Outputs

| Nome | Descrição |
| --- | --- |
| `firewalls` | Mapa completo (`id`, `name`, `self_link`) de cada regra de firewall criada. |
| `ids` | Mapa com o ID de cada regra de firewall criada. |

### Testes

```bash
terraform -chdir=modules/gcp/firewall init -backend=false
terraform -chdir=modules/gcp/firewall test
```
