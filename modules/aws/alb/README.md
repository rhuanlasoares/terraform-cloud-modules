# AWS ALB Module

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Terraform module to provision AWS Application Load Balancers (`aws_lb`), IP-mode Target Groups (`aws_lb_target_group`), HTTPS/HTTP Listeners (`aws_lb_listener`), routing rules (`aws_lb_listener_rule`), and optional Regional AWS WAFv2 associations (`aws_wafv2_web_acl_association`) through a single `albs` map.

Safe by default: `internal` defaults to `true` (ideal behind CloudFront VPC Origin or for internal backend routing) and `drop_invalid_header_fields` defaults to `true`.

### Managed Resources

| Resource | Description | Creation |
| --- | --- | --- |
| `aws_lb` | Creates each Application Load Balancer declared in `var.albs`. | Required (per entry in `albs`) |
| `aws_lb_target_group` | Creates target groups (`target_type = "ip"` by default for Fargate). | Optional (`target_groups`) |
| `aws_lb_listener` | Creates HTTPS listeners or HTTP→HTTPS redirects (plus internal HTTP when `internal = true`). | Optional (`listeners`) |
| `aws_lb_listener_rule` | Host, path, or HTTP-header based routing rules. | Optional (`listener_rules`) |
| `aws_wafv2_web_acl_association` | Associates a Regional WAFv2 Web ACL with the ALB. | Conditional (`waf_acl_arn != null`) |

### Built-in Validations

- Requires at least 2 `subnet_ids`, 1 `security_group_ids`, and valid `desync_mitigation_mode`.
- When `internal = false`, HTTP listeners are only allowed as `redirect` actions (enforcing HTTPS).
- HTTPS listeners require `certificate_arn`; `forward` actions must target an existing `target_group_key` or `target_group_arn`.

### Usage

See ready-to-use examples:
- [examples/basic](examples/basic/main.tf) — Internal ALB for VPC Origin or internal workloads.
- [examples/complete](examples/complete/main.tf) — Internal ALB for CloudFront VPC Origin alongside a Regional HTTPS ALB with WAFv2 and HTTP→HTTPS redirect.

### Requirements

| Name | Version |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/aws` | `~> 6.75.0` |

### Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `default_tags` | `map(string)` | `{}` | Default tags merged into all taggable AWS resources. |
| `albs` | `map(object(...))` | `{}` | Map of ALBs, Target Groups, Listeners, Listener Rules, and optional Regional WAFv2 ARN. |

### Outputs

| Name | Description |
| --- | --- |
| `albs` | Full metadata map (`id`, `arn`, `dns_name`, `zone_id`, `internal`) for each ALB. |
| `arns` | Map of ALB ARNs. |
| `dns_names` | Map of ALB DNS names. |
| `target_group_arns` | Map of Target Group ARNs (`<alb>|<target_group>`), ready for `modules/aws/ecs`. |

### Tests

```bash
terraform -chdir=modules/aws/alb init -backend=false
terraform -chdir=modules/aws/alb test
```

---

<a id="pt-br"></a>

## Português

Módulo Terraform para provisionar Application Load Balancers (`aws_lb`), Target Groups em modo IP (`aws_lb_target_group`), Listeners HTTPS/HTTP (`aws_lb_listener`), regras de roteamento (`aws_lb_listener_rule`) e associação opcional ao AWS WAFv2 Regional (`aws_wafv2_web_acl_association`) através de um único mapa (`albs`).

Seguro por padrão: `internal = true` (ideal atrás de CloudFront VPC Origin ou para roteamento interno) e `drop_invalid_header_fields = true`.

### Recursos gerenciados

| Recurso | Descrição | Criação |
| --- | --- | --- |
| `aws_lb` | Cria cada Application Load Balancer declarado em `var.albs`. | Obrigatório (por item em `albs`) |
| `aws_lb_target_group` | Cria Target Groups (`target_type = "ip"` por padrão para Fargate). | Opcional (`target_groups`) |
| `aws_lb_listener` | Cria Listeners HTTPS ou redirects HTTP→HTTPS (além de HTTP interno quando `internal = true`). | Opcional (`listeners`) |
| `aws_lb_listener_rule` | Regras de roteamento por host, path ou HTTP headers. | Opcional (`listener_rules`) |
| `aws_wafv2_web_acl_association` | Associa uma Web ACL do WAFv2 Regional ao ALB. | Condicional (`waf_acl_arn != null`) |

### Validações integradas

- Exige ao menos 2 `subnet_ids`, 1 `security_group_ids` e `desync_mitigation_mode` válido.
- Quando `internal = false`, listeners HTTP são permitidos apenas com ação `redirect` (impondo HTTPS).
- Listeners HTTPS exigem `certificate_arn`; ações `forward` devem apontar para `target_group_key` existente ou `target_group_arn`.

### Como usar

Veja exemplos prontos em:
- [examples/basic](examples/basic/main.tf) — ALB interno para VPC Origin ou tráfego interno.
- [examples/complete](examples/complete/main.tf) — ALB interno para CloudFront VPC Origin e ALB regional HTTPS com WAFv2 e redirect HTTP→HTTPS.

### Requisitos

| Nome | Versão |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/aws` | `~> 6.75.0` |

### Inputs

| Nome | Tipo | Padrão | Descrição |
| --- | --- | --- | --- |
| `default_tags` | `map(string)` | `{}` | Tags padrão mescladas nos recursos AWS com suporte a tags. |
| `albs` | `map(object(...))` | `{}` | Mapa de ALBs, Target Groups, Listeners, Listener Rules e WAFv2 Regional opcional. |

### Outputs

| Nome | Descrição |
| --- | --- |
| `albs` | Mapa completo (`id`, `arn`, `dns_name`, `zone_id`, `internal`) de cada ALB. |
| `arns` | Mapa com os ARNs dos ALBs. |
| `dns_names` | Mapa com os DNS names dos ALBs. |
| `target_group_arns` | Mapa com os ARNs dos Target Groups (`<alb>|<target_group>`), pronto para `modules/aws/ecs`. |

### Testes

```bash
terraform -chdir=modules/aws/alb init -backend=false
terraform -chdir=modules/aws/alb test
```
