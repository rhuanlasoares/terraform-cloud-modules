# Módulo GCP Network

Módulo Terraform para provisionar uma ou mais VPCs no Google Cloud (GCP) com subnets, Private Services Access (PSA), Cloud Routers e Cloud NATs opcionais através de um único mapa (`networks`).

## Recursos gerenciados

| Recurso | Descrição | Criação |
| --- | --- | --- |
| `google_compute_network` | Cria cada VPC declarada em `var.networks`. | Obrigatório (por item em `networks`) |
| `google_compute_subnetwork` | Cria subnets regionais com Private Google Access configurável. | Opcional (`subnets`) |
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

## Como usar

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

## Requisitos

| Nome | Versão |
| --- | --- |
| `terraform` | `>= 1.7.0` |
| `hashicorp/google` | `~> 8.0` |

## Inputs

| Nome | Tipo | Padrão | Descrição |
| --- | --- | --- | --- |
| `default_labels` | `map(string)` | `{}` | Labels padrão mescladas nos recursos com suporte a `labels`. |
| `networks` | `map(object(...))` | `{}` | Mapa de VPCs e seus recursos opcionais (`subnets`, `psa`, `routers`, `nats`). |

## Outputs

| Nome | Descrição |
| --- | --- |
| `vpc_ids` | Mapa com o ID de cada VPC criada (chave: nome da VPC). |
| `subnet_ids` | Mapa com o ID de cada subnet criada (chave: `<vpc>-<subnet>`). |

## Testes

```bash
terraform -chdir=modules/gcp/network init -backend=false
terraform -chdir=modules/gcp/network test
```
