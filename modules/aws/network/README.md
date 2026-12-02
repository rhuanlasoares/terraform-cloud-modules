# Módulo AWS Network

Módulo Terraform para provisionar uma ou mais VPCs na AWS com seus componentes de rede opcionais de forma declarativa através de um único mapa (`networks`).

## Recursos gerenciados

| Recurso | Descrição | Criação |
| --- | --- | --- |
| `aws_vpc` | Cria cada VPC declarada em `var.networks`. | Obrigatório (por item em `networks`) |
| `aws_internet_gateway` | Anexa um Internet Gateway à VPC. | Condicional (`create_igw = true`) |
| `aws_subnet` | Cria subnets zonais na VPC. | Opcional (`subnets`) |
| `aws_eip` | Aloca Elastic IP para cada NAT Gateway. | Opcional (`nat_gateways`) |
| `aws_nat_gateway` | Cria NAT Gateway na subnet indicada. | Opcional (`nat_gateways`) |
| `aws_route_table` | Cria tabelas de roteamento customizadas. | Opcional (`route_tables`) |
| `aws_route` | Adiciona rotas apontando para IGW ou NAT Gateway. | Opcional (`route_tables.*.routes`) |
| `aws_route_table_association` | Associa subnets às respectivas Route Tables. | Opcional (`route_tables.*.subnet_names`) |

### Precedência de tags

Todos os recursos que suportam `tags` (`aws_vpc`, `aws_internet_gateway`, `aws_subnet`, `aws_eip`, `aws_nat_gateway` e `aws_route_table`) recebem o merge das tags nesta ordem de precedência (da menor para a maior):

1. `var.default_tags`
2. `networks.<vpc>.tags`
3. `<recurso>.tags` (subnet, NAT Gateway ou Route Table)
4. `Name` (definido automaticamente pelo módulo)

### Validações integradas

A variável `networks` valida automaticamente em tempo de plano:
- Uma rota só pode definir `use_igw = true` se `create_igw = true` na VPC.
- Todo `nat_gateway` deve referenciar uma `subnet_name` existente na mesma VPC.
- Toda rota com `nat_gateway_name` deve referenciar um NAT Gateway existente na mesma VPC.
- Toda `subnet_name` listada em `route_tables.*.subnet_names` deve existir na mesma VPC.

## Como usar

```hcl
module "network" {
  source = "./modules/aws/network"

  default_tags = {
    managed_by  = "terraform"
    environment = "prod"
  }

  networks = {
    "vpc-prod" = {
      cidr_block = "10.0.0.0/16"
      create_igw = true

      subnets = {
        "public-1a"  = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a", map_public_ip_on_launch = true }
        "private-1a" = { cidr_block = "10.0.10.0/24", availability_zone = "us-east-1a" }
      }

      nat_gateways = {
        "nat-1a" = { subnet_name = "public-1a" }
      }

      route_tables = {
        "rt-public" = {
          subnet_names = ["public-1a"]
          routes       = [{ destination_cidr_block = "0.0.0.0/0", use_igw = true }]
        }
        "rt-private" = {
          subnet_names = ["private-1a"]
          routes       = [{ destination_cidr_block = "0.0.0.0/0", nat_gateway_name = "nat-1a" }]
        }
      }
    }
  }
}
```

Veja exemplos prontos em:
- [examples/basic](examples/basic/main.tf) — VPC isolada sem IGW nem NAT.
- [examples/complete](examples/complete/main.tf) — Topologia pública e privada completa com IGW, NAT Gateway e Route Tables.

## Requisitos

| Nome | Versão |
| --- | --- |
| `terraform` | `>= 1.7.0` |
| `hashicorp/aws` | `~> 6.0` |

## Inputs

| Nome | Tipo | Padrão | Descrição |
| --- | --- | --- | --- |
| `default_tags` | `map(string)` | `{}` | Tags padrão mescladas em todos os recursos com suporte a `tags`. |
| `networks` | `map(object(...))` | `{}` | Mapa de VPCs e seus recursos opcionais (`subnets`, `nat_gateways`, `route_tables`). |

## Outputs

| Nome | Descrição |
| --- | --- |
| `vpc_ids` | Mapa com o ID de cada VPC criada (chave: nome da VPC). |
| `subnet_ids` | Mapa com o ID de cada subnet criada (chave: `<vpc>-<subnet>`). |
| `nat_gateway_public_ips` | Mapa com os IPs públicos alocados para os NAT Gateways (chave: `<vpc>-<nat>`). |

## Testes

```bash
terraform -chdir=modules/aws/network init -backend=false
terraform -chdir=modules/aws/network test
```
