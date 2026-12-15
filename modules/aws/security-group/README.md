# AWS Security Group Module

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Terraform module to provision one or more AWS Security Groups with decoupled ingress and egress rules (`aws_vpc_security_group_ingress_rule` and `aws_vpc_security_group_egress_rule`) through a single `security_groups` map.

Using standalone rule resources instead of inline `ingress`/`egress` blocks avoids Terraform dependency cycles when chaining Security Groups together (for example, `ALB -> ECS Frontend -> ECS Backend`) via `referenced_sg_key`.

### Managed Resources

| Resource | Description | Creation |
| --- | --- | --- |
| `aws_security_group` | Creates each Security Group declared in `var.security_groups`. | Required (per entry in `security_groups`) |
| `aws_vpc_security_group_ingress_rule` | Creates decoupled ingress rules supporting CIDR, Prefix List, external SG ID, or `referenced_sg_key`. | Optional (`ingress_rules`) |
| `aws_vpc_security_group_egress_rule` | Creates decoupled egress rules supporting CIDR, Prefix List, external SG ID, or `referenced_sg_key`. | Optional (`egress_rules`) |

### Built-in Validations

The `security_groups` variable validates at plan time:
- Every Security Group defines a non-empty `vpc_id`, does not set both `name` and `name_prefix`, and its resolved name does not start with `sg-` (reserved by AWS).
- Every ingress/egress rule defines **exactly one** source/destination among `cidr_ipv4`, `cidr_ipv6`, `prefix_list_id`, `referenced_security_group_id`, or `referenced_sg_key`.
- Any `referenced_sg_key` matches an existing key in `var.security_groups`.
- `tcp`/`udp` rules provide valid `from_port`/`to_port` (`0–65535`, `from <= to`); `-1` rules omit ports.

### Usage

```hcl
module "security_group" {
  source = "./modules/aws/security-group"

  security_groups = {
    "alb-sg" = {
      vpc_id = module.network.vpc_ids["vpc-prod"]
    }
    "ecs-frontend-sg" = {
      vpc_id = module.network.vpc_ids["vpc-prod"]
      ingress_rules = {
        "from-alb" = {
          ip_protocol       = "tcp"
          from_port         = 3000
          to_port           = 3000
          referenced_sg_key = "alb-sg"
        }
      }
    }
  }
}
```

Ready-to-use examples:
- [examples/basic](examples/basic/main.tf) — Single internal Security Group.
- [examples/complete](examples/complete/main.tf) — Chained `ALB -> ECS Frontend -> ECS Backend` Security Groups.

### Requirements

| Name | Version |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/aws` | `~> 6.75.0` |

### Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `default_tags` | `map(string)` | `{}` | Default tags merged into all taggable AWS resources. |
| `security_groups` | `map(object(...))` | `{}` | Map of Security Groups and their decoupled ingress/egress rules. |

### Outputs

| Name | Description |
| --- | --- |
| `security_groups` | Map with metadata (`id`, `arn`, `name`) for each Security Group. |
| `ids` | Map of each created Security Group ID. |
| `arns` | Map of each created Security Group ARN. |

### Tests

```bash
terraform -chdir=modules/aws/security-group init -backend=false
terraform -chdir=modules/aws/security-group test
```

---

<a id="pt-br"></a>

## Português

Módulo Terraform para provisionar um ou mais Security Groups na AWS com regras desacopladas de ingress e egress (`aws_vpc_security_group_ingress_rule` e `aws_vpc_security_group_egress_rule`) através de um único mapa (`security_groups`).

O uso de recursos independentes de regras em vez de blocos inline evita ciclos de dependência no Terraform ao encadear Security Groups (ex.: `ALB -> ECS Frontend -> ECS Backend`) usando `referenced_sg_key`.

### Recursos gerenciados

| Recurso | Descrição | Criação |
| --- | --- | --- |
| `aws_security_group` | Cria cada Security Group declarado em `var.security_groups`. | Obrigatório (por item em `security_groups`) |
| `aws_vpc_security_group_ingress_rule` | Cria regras de ingress desacopladas por CIDR, Prefix List, SG externo ou `referenced_sg_key`. | Opcional (`ingress_rules`) |
| `aws_vpc_security_group_egress_rule` | Cria regras de egress desacopladas por CIDR, Prefix List, SG externo ou `referenced_sg_key`. | Opcional (`egress_rules`) |

### Validações integradas

A variável `security_groups` valida em tempo de plano:
- Todo Security Group informa `vpc_id` não vazio, não combina `name` com `name_prefix` e não inicia o nome com `sg-` (reservado pela AWS).
- Toda regra define **exatamente um** alvo entre `cidr_ipv4`, `cidr_ipv6`, `prefix_list_id`, `referenced_security_group_id` ou `referenced_sg_key`.
- Todo `referenced_sg_key` referencia uma chave existente em `var.security_groups`.
- Regras `tcp`/`udp` definem `from_port` e `to_port` válidos (`0–65535`, `from <= to`); regras `-1` não definem portas.

### Como usar

```hcl
module "security_group" {
  source = "./modules/aws/security-group"

  security_groups = {
    "alb-sg" = {
      vpc_id = module.network.vpc_ids["vpc-prod"]
    }
    "ecs-frontend-sg" = {
      vpc_id = module.network.vpc_ids["vpc-prod"]
      ingress_rules = {
        "from-alb" = {
          ip_protocol       = "tcp"
          from_port         = 3000
          to_port           = 3000
          referenced_sg_key = "alb-sg"
        }
      }
    }
  }
}
```

Veja exemplos prontos em:
- [examples/basic](examples/basic/main.tf) — Security Group único para aplicação interna.
- [examples/complete](examples/complete/main.tf) — Encadeamento completo `ALB -> ECS Frontend -> ECS Backend`.

### Requisitos

| Nome | Versão |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/aws` | `~> 6.75.0` |

### Inputs

| Nome | Tipo | Padrão | Descrição |
| --- | --- | --- | --- |
| `default_tags` | `map(string)` | `{}` | Tags padrão mescladas em todos os recursos AWS que suportam tags. |
| `security_groups` | `map(object(...))` | `{}` | Mapa de Security Groups e suas regras desacopladas de ingress/egress. |

### Outputs

| Nome | Descrição |
| --- | --- |
| `security_groups` | Mapa completo (`id`, `arn`, `name`) de cada Security Group criado. |
| `ids` | Mapa com o ID de cada Security Group criado. |
| `arns` | Mapa com o ARN de cada Security Group criado. |

### Testes

```bash
terraform -chdir=modules/aws/security-group init -backend=false
terraform -chdir=modules/aws/security-group test
```
