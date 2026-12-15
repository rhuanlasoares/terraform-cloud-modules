# AWS CloudFront Module

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Terraform module to provision Amazon CloudFront Distributions (`aws_cloudfront_distribution`), CloudFront VPC Origins (`aws_cloudfront_vpc_origin` for private connectivity to Internal ALBs), Security Response Headers Policies (`aws_cloudfront_response_headers_policy`), and Origin Access Controls (`aws_cloudfront_origin_access_control`) through declarative maps.

This enables the gold-standard exposure pattern for AWS `frontend` ECS services: **ECS Tasks run privately in private subnets → Internal ALB in private subnets → CloudFront VPC Origin → WAFv2 (`CLOUDFRONT`) + ACM TLS 1.2+ + Security Headers at the edge**.

### Managed Resources

| Resource | Description | Creation |
| --- | --- | --- |
| `aws_cloudfront_vpc_origin` | Connects CloudFront privately to an internal ALB/NLB inside the VPC. | Optional (`vpc_origins`) |
| `aws_cloudfront_origin_access_control` | Creates OAC for S3 or other origins. | Optional (`origin_access_controls`) |
| `aws_cloudfront_response_headers_policy` | Configures HSTS, X-Frame-Options, X-Content-Type-Options, XSS Protection, Referrer-Policy, and CSP. | Optional (`response_headers_policies`) |
| `aws_cloudfront_distribution` | Creates CloudFront distributions with HTTPS enforcement and optional WAFv2. | Required (per entry in `distributions`) |

### Built-in Validations

- `viewer_protocol_policy` must always be `redirect-to-https` or `https-only` (`allow-all` is blocked).
- Custom `aliases` require an `acm_certificate_arn` (in `us-east-1`) and `minimum_protocol_version` `TLSv1.2_2021` or `TLSv1.3_2025`.
- References (`target_origin_id`, `vpc_origin_key`, `origin_access_control_key`, `response_headers_policy_key`) are validated at plan time.

### Usage

See ready-to-use examples:
- [examples/basic](examples/basic/main.tf) — CloudFront distribution pointing to an internal ALB via VPC Origin with WAFv2.
- [examples/complete](examples/complete/main.tf) — Production CloudFront with custom domain/ACM, WAFv2, VPC Origin to Internal ALB, S3 OAC for static assets, and strict Security Response Headers.

### Requirements

| Name | Version |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/aws` | `~> 6.75.0` |

### Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `default_tags` | `map(string)` | `{}` | Default tags merged into all taggable AWS resources. |
| `vpc_origins` | `map(object(...))` | `{}` | Map of CloudFront VPC Origins targeting internal ELBs. |
| `origin_access_controls` | `map(object(...))` | `{}` | Map of Origin Access Controls (OAC). |
| `response_headers_policies` | `map(object(...))` | `{}` | Map of security response header policies. |
| `distributions` | `map(object(...))` | `{}` | Map of CloudFront distributions. |

### Outputs

| Name | Description |
| --- | --- |
| `distributions` | Full metadata map (`id`, `arn`, `domain_name`, `hosted_zone_id`) for each distribution. |
| `vpc_origin_ids` | Map of VPC Origin IDs. |
| `response_headers_policy_ids` | Map of Response Headers Policy IDs. |
| `origin_access_control_ids` | Map of Origin Access Control IDs. |

### Tests

```bash
terraform -chdir=modules/aws/cloudfront init -backend=false
terraform -chdir=modules/aws/cloudfront test
```

---

<a id="pt-br"></a>

## Português

Módulo Terraform para provisionar Distribuições Amazon CloudFront (`aws_cloudfront_distribution`), CloudFront VPC Origins (`aws_cloudfront_vpc_origin` para conexão privada com ALBs Internos), políticas de headers de segurança (`aws_cloudfront_response_headers_policy`) e Origin Access Controls (`aws_cloudfront_origin_access_control`) através de mapas declarativos.

Viabiliza o padrão ouro de exposição para serviços ECS `frontend` na AWS: **Tasks ECS em subnets privadas → ALB Interno em subnets privadas → CloudFront VPC Origin → WAFv2 (`CLOUDFRONT`) + ACM TLS 1.2+ + Security Headers na borda**.

### Recursos gerenciados

| Recurso | Descrição | Criação |
| --- | --- | --- |
| `aws_cloudfront_vpc_origin` | Conecta o CloudFront de forma privada a um ALB/NLB interno na VPC. | Opcional (`vpc_origins`) |
| `aws_cloudfront_origin_access_control` | Cria OAC para S3 ou outras origens. | Opcional (`origin_access_controls`) |
| `aws_cloudfront_response_headers_policy` | Configura HSTS, X-Frame-Options, X-Content-Type-Options, XSS Protection, Referrer-Policy e CSP. | Opcional (`response_headers_policies`) |
| `aws_cloudfront_distribution` | Cria distribuições CloudFront impondo HTTPS e WAFv2 opcional. | Obrigatório (por item em `distributions`) |

### Validações integradas

- `viewer_protocol_policy` aceita apenas `redirect-to-https` ou `https-only` (`allow-all` é bloqueado).
- `aliases` customizados exigem `acm_certificate_arn` (em `us-east-1`) e `minimum_protocol_version` `TLSv1.2_2021` ou `TLSv1.3_2025`.
- Valida referências de `target_origin_id`, `vpc_origin_key`, `origin_access_control_key` e `response_headers_policy_key` em tempo de plano.

### Como usar

Veja exemplos prontos em:
- [examples/basic](examples/basic/main.tf) — Distribuição CloudFront apontando para ALB interno via VPC Origin com WAFv2.
- [examples/complete](examples/complete/main.tf) — CloudFront de produção com domínio customizado/ACM, WAFv2, VPC Origin para ALB Interno, OAC S3 para assets estáticos e Security Response Headers.

### Requisitos

| Nome | Versão |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/aws` | `~> 6.75.0` |

### Inputs

| Nome | Tipo | Padrão | Descrição |
| --- | --- | --- | --- |
| `default_tags` | `map(string)` | `{}` | Tags padrão mescladas nos recursos AWS com suporte a tags. |
| `vpc_origins` | `map(object(...))` | `{}` | Mapa de CloudFront VPC Origins para ELBs internos. |
| `origin_access_controls` | `map(object(...))` | `{}` | Mapa de Origin Access Controls (OAC). |
| `response_headers_policies` | `map(object(...))` | `{}` | Mapa de políticas de Security Response Headers. |
| `distributions` | `map(object(...))` | `{}` | Mapa de distribuições CloudFront. |

### Outputs

| Nome | Descrição |
| --- | --- |
| `distributions` | Mapa completo (`id`, `arn`, `domain_name`, `hosted_zone_id`) de cada distribuição. |
| `vpc_origin_ids` | Mapa com os IDs dos VPC Origins criados. |
| `response_headers_policy_ids` | Mapa com os IDs das Response Headers Policies. |
| `origin_access_control_ids` | Mapa com os IDs dos Origin Access Controls. |

### Testes

```bash
terraform -chdir=modules/aws/cloudfront init -backend=false
terraform -chdir=modules/aws/cloudfront test
```
