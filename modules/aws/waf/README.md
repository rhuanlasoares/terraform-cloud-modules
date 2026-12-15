# AWS WAFv2 Module

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Terraform module to provision AWS WAFv2 IP Sets (`aws_wafv2_ip_set`) and Web ACLs (`aws_wafv2_web_acl`) for both CloudFront (`scope = "CLOUDFRONT"`, automatically pinned to `us-east-1`) and Regional resources (`scope = "REGIONAL"`, such as ALBs) through declarative `ip_sets` and `web_acls` maps.

### Managed Resources

| Resource | Description | Creation |
| --- | --- | --- |
| `aws_wafv2_ip_set` | Creates reusable IPv4/IPv6 IP sets. | Optional (`ip_sets`) |
| `aws_wafv2_web_acl` | Creates Web ACLs with Managed Rule Groups, Rate Limiting, IP rules, and Geo rules. | Required (per entry in `web_acls`) |

### Built-in Validations

- `scope` must be `REGIONAL` or `CLOUDFRONT` (`CLOUDFRONT` requires `us-east-1`).
- Rule priorities must be unique across all rule types within each Web ACL.
- Validates rate-limit evaluation windows (`60`, `120`, `300`, `600`), IP set references, and non-empty geo country codes.

### Usage

See ready-to-use examples:
- [examples/basic](examples/basic/main.tf) — Edge WAFv2 for CloudFront with AWS Common rules and rate limiting.
- [examples/complete](examples/complete/main.tf) — Multi-scope CloudFront + Regional WAFv2 with IP sets, OWASP rules, rate limiting, and geo blocking.

### Requirements

| Name | Version |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/aws` | `~> 6.75.0` |

### Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `default_tags` | `map(string)` | `{}` | Default tags merged into all taggable AWS resources. |
| `ip_sets` | `map(object(...))` | `{}` | Map of reusable WAFv2 IP Sets. |
| `web_acls` | `map(object(...))` | `{}` | Map of WAFv2 Web ACLs and declarative security rules. |

### Outputs

| Name | Description |
| --- | --- |
| `web_acls` | Map with metadata (`id`, `arn`, `name`, `capacity`) for each Web ACL. |
| `arns` | Map of Web ACL ARNs (attach to CloudFront via `web_acl_id` or Regional ALB via `waf_acl_arn`). |
| `ip_set_arns` | Map of IP Set ARNs. |

### Tests

```bash
terraform -chdir=modules/aws/waf init -backend=false
terraform -chdir=modules/aws/waf test
```

---

<a id="pt-br"></a>

## Português

Módulo Terraform para provisionar IP Sets (`aws_wafv2_ip_set`) e Web ACLs do AWS WAFv2 (`aws_wafv2_web_acl`) tanto para CloudFront (`scope = "CLOUDFRONT"`, automaticamente fixado em `us-east-1`) quanto para recursos regionais (`scope = "REGIONAL"`, como ALBs) usando mapas declarativos (`ip_sets` e `web_acls`).

### Recursos gerenciados

| Recurso | Descrição | Criação |
| --- | --- | --- |
| `aws_wafv2_ip_set` | Cria IP Sets IPv4/IPv6 reutilizáveis. | Opcional (`ip_sets`) |
| `aws_wafv2_web_acl` | Cria Web ACLs com Managed Rules, Rate Limiting, regras de IP e Geo Match. | Obrigatório (por item em `web_acls`) |

### Validações integradas

- `scope` aceita `REGIONAL` ou `CLOUDFRONT` (`CLOUDFRONT` exige `us-east-1`).
- Prioridades numéricas devem ser únicas entre todas as regras dentro de cada Web ACL.
- Valida janelas de Rate Limiting (`60`, `120`, `300`, `600`), referências a IP Sets e listas não vazias de países.

### Como usar

Veja exemplos prontos em:
- [examples/basic](examples/basic/main.tf) — WAFv2 de borda para CloudFront com Managed Rules e Rate Limiting.
- [examples/complete](examples/complete/main.tf) — WAFv2 CloudFront e Regional completo com IP Sets, regras OWASP, Rate Limiting e Geo Blocking.

### Requisitos

| Nome | Versão |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/aws` | `~> 6.75.0` |

### Inputs

| Nome | Tipo | Padrão | Descrição |
| --- | --- | --- | --- |
| `default_tags` | `map(string)` | `{}` | Tags padrão mescladas em todos os recursos AWS com suporte a tags. |
| `ip_sets` | `map(object(...))` | `{}` | Mapa de IP Sets reutilizáveis. |
| `web_acls` | `map(object(...))` | `{}` | Mapa de Web ACLs do WAFv2 e regras declarativas de segurança. |

### Outputs

| Nome | Descrição |
| --- | --- |
| `web_acls` | Mapa completo (`id`, `arn`, `name`, `capacity`) de cada Web ACL. |
| `arns` | Mapa com os ARNs das Web ACLs (para CloudFront via `web_acl_id` ou ALB Regional via `waf_acl_arn`). |
| `ip_set_arns` | Mapa com os ARNs dos IP Sets criados. |

### Testes

```bash
terraform -chdir=modules/aws/waf init -backend=false
terraform -chdir=modules/aws/waf test
```
