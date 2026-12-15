# GCP Network Module

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Terraform module to provision one or more Google Cloud (GCP) VPCs with optional subnets, Private Services Access (PSA), Cloud Routers, and Cloud NATs through a single `networks` map.

### Managed Resources

| Resource | Description | Creation |
| --- | --- | --- |
| `google_compute_network` | Creates each VPC declared in `var.networks`. | Required (per entry in `networks`) |
| `google_compute_subnetwork` | Creates regional subnets with configurable Private Google Access and optional `purpose`/`role` (e.g. `REGIONAL_MANAGED_PROXY` proxy-only subnets). | Optional (`subnets`) |
| `google_compute_global_address` | Reserves an internal IP range for Private Services Access (VPC Peering). | Optional (`psa != null`) |
| `google_service_networking_connection` | Establishes peering with `servicenetworking.googleapis.com`. | Optional (`psa != null`) |
| `google_compute_router` | Creates regional Cloud Routers with BGP configuration (ASN). | Optional (`routers`) |
| `google_compute_router_nat` | Creates a Cloud NAT with automatic IP allocation attached to a Cloud Router. | Optional (`nats`) |

### Label Precedence

Among the resources in this module, only `google_compute_global_address` supports the `labels` attribute in the `hashicorp/google` provider. It receives merged labels in the following precedence order (lowest to highest):

1. `var.default_labels`
2. `networks.<vpc>.labels`
3. `networks.<vpc>.psa.labels`

### Built-in Validations

The `networks` variable automatically validates at plan time:
- Every Cloud NAT (`nats`) must reference a `router_name` declared in `routers` within the same VPC.
- Every Cloud NAT must be in the same `region` as its referenced Cloud Router.
- Subnets with `purpose` set to `REGIONAL_MANAGED_PROXY` or `GLOBAL_MANAGED_PROXY` must define `role` (`ACTIVE` or `BACKUP`) and cannot set `private_ip_google_access = true`.

### Usage

```hcl
module "network" {
  source = "./modules/gcp/network"

  default_labels = {
    managed_by  = "terraform"
    environment = "prod"
  }

  networks = {
    "vpc-prod" = {
      project_id = "my-gcp-project-prod"

      subnets = {
        "subnet-app" = {
          region        = "southamerica-east1"
          ip_cidr_range = "10.0.1.0/24"
        }
      }

      psa = {
        address       = "10.0.16.0"
        prefix_length = 20
      }

      routers = {
        "router-sa" = {
          region = "southamerica-east1"
        }
      }

      nats = {
        "nat-sa" = {
          router_name = "router-sa"
          region      = "southamerica-east1"
        }
      }
    }
  }
}
```

Ready-to-use examples:
- [examples/basic](examples/basic/main.tf) — VPC with subnet and Private Services Access (no Router/NAT).
- [examples/complete](examples/complete/main.tf) — Full topology with subnets, PSA, Cloud Router, and Cloud NAT.

### Requirements

| Name | Version |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/google` | `~> 8.12.0` |

### Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `default_labels` | `map(string)` | `{}` | Default labels merged into resources supporting `labels`. |
| `networks` | `map(object(...))` | `{}` | Map of VPCs and their optional resources (`subnets`, `psa`, `routers`, `nats`). |

### Outputs

| Name | Description |
| --- | --- |
| `vpc_ids` | Map of each created VPC ID (key: VPC name). |
| `subnet_ids` | Map of each created subnet ID (key: `<vpc>-<subnet>`). |

### Tests

```bash
terraform -chdir=modules/gcp/network init -backend=false
terraform -chdir=modules/gcp/network test
```

---

<a id="pt-br"></a>

## Português

Módulo Terraform para provisionar uma ou mais VPCs no Google Cloud (GCP) com subnets, Private Services Access (PSA), Cloud Routers e Cloud NATs opcionais através de um único mapa (`networks`).

### Recursos gerenciados

| Recurso | Descrição | Criação |
| --- | --- | --- |
| `google_compute_network` | Cria cada VPC declarada em `var.networks`. | Obrigatório (por item em `networks`) |
| `google_compute_subnetwork` | Cria subnets regionais com Private Google Access configurável e suporte opcional a `purpose`/`role` (ex.: `REGIONAL_MANAGED_PROXY` para proxy-only subnets). | Opcional (`subnets`) |
| `google_compute_global_address` | Reserva o bloco IP interno para Private Services Access (VPC Peering). | Opcional (`psa != null`) |
| `google_service_networking_connection` | Estabelece o peering com `servicenetworking.googleapis.com`. | Opcional (`psa != null`) |
| `google_compute_router` | Cria Cloud Routers regionais com configuração BGP (ASN). | Opcional (`routers`) |
| `google_compute_router_nat` | Cria Cloud NAT com alocação automática de IP vinculado a um Cloud Router. | Opcional (`nats`) |

### Precedência de labels

Entre os recursos deste módulo, apenas `google_compute_global_address` possui o atributo `labels` no provider `hashicorp/google`. Ele recebe o merge nesta ordem de precedência (da menor para a maior):

1. `var.default_labels`
2. `networks.<vpc>.labels`
3. `networks.<vpc>.psa.labels`

### Validações integradas

A variável `networks` valida automaticamente em tempo de plano:
- Todo Cloud NAT (`nats`) deve referenciar um `router_name` declarado em `routers` na mesma VPC.
- Todo Cloud NAT deve estar na mesma `region` do Cloud Router referenciado.
- Subnets com `purpose` igual a `REGIONAL_MANAGED_PROXY` ou `GLOBAL_MANAGED_PROXY` exigem `role` (`ACTIVE` ou `BACKUP`) e não devem habilitar `private_ip_google_access = true`.

### Como usar

```hcl
module "network" {
  source = "./modules/gcp/network"

  default_labels = {
    managed_by  = "terraform"
    environment = "prod"
  }

  networks = {
    "vpc-prod" = {
      project_id = "meu-projeto-gcp-prod"

      subnets = {
        "subnet-app" = {
          region        = "southamerica-east1"
          ip_cidr_range = "10.0.1.0/24"
        }
      }

      psa = {
        address       = "10.0.16.0"
        prefix_length = 20
      }

      routers = {
        "router-sa" = {
          region = "southamerica-east1"
        }
      }

      nats = {
        "nat-sa" = {
          router_name = "router-sa"
          region      = "southamerica-east1"
        }
      }
    }
  }
}
```

Veja exemplos prontos em:
- [examples/basic](examples/basic/main.tf) — VPC com subnet e Private Services Access (sem Router/NAT).
- [examples/complete](examples/complete/main.tf) — Topologia completa com subnets, PSA, Cloud Router e Cloud NAT.

### Requisitos

| Nome | Versão |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/google` | `~> 8.12.0` |

### Inputs

| Nome | Tipo | Padrão | Descrição |
| --- | --- | --- | --- |
| `default_labels` | `map(string)` | `{}` | Labels padrão mescladas nos recursos com suporte a `labels`. |
| `networks` | `map(object(...))` | `{}` | Mapa de VPCs e seus recursos opcionais (`subnets`, `psa`, `routers`, `nats`). |

### Outputs

| Nome | Descrição |
| --- | --- |
| `vpc_ids` | Mapa com o ID de cada VPC criada (chave: nome da VPC). |
| `subnet_ids` | Mapa com o ID de cada subnet criada (chave: `<vpc>-<subnet>`). |

### Testes

```bash
terraform -chdir=modules/gcp/network init -backend=false
terraform -chdir=modules/gcp/network test
```
