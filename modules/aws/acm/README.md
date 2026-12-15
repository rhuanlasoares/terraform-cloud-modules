# AWS ACM Module

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Terraform module to provision AWS Certificate Manager (ACM) TLS certificates with optional automatic Route53 DNS validation and inline `region` support (ideal for provisioning CloudFront certificates in `us-east-1` from any primary stack region).

### Managed Resources

| Resource | Description | Creation |
| --- | --- | --- |
| `aws_acm_certificate` | Requests each ACM certificate declared in `var.certificates`. | Required (per entry in `certificates`) |
| `aws_route53_record` | Creates DNS validation CNAME records in Route53. | Conditional (`route53_zone_id != null && validation_method == "DNS"`) |
| `aws_acm_certificate_validation` | Waits for DNS validation completion. | Conditional (`validate_certificate = true && route53_zone_id != null`) |

### Built-in Validations

- `domain_name` must be non-empty, `validation_method` must be `DNS` or `EMAIL`, and `key_algorithm` must be `RSA_2048`, `EC_prime256v1`, or `EC_secp384r1`.
- `route53_zone_id` can only be used with `validation_method = "DNS"`.

### Usage

See ready-to-use examples:
- [examples/basic](examples/basic/main.tf) — Regional ACM certificate without Route53 automation.
- [examples/complete](examples/complete/main.tf) — Multi-region certificates (CloudFront in `us-east-1` + regional ALB) with Route53 validation.

### Requirements

| Name | Version |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/aws` | `~> 6.75.0` |

### Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `default_tags` | `map(string)` | `{}` | Default tags merged into all taggable AWS resources. |
| `certificates` | `map(object(...))` | `{}` | Map of ACM certificates and optional Route53 validation config. |

### Outputs

| Name | Description |
| --- | --- |
| `certificates` | Full metadata map for each ACM certificate (prefers validated ARN when available). |
| `arns` | Map of validated (or raw) certificate ARNs ready for ALB / CloudFront. |

### Tests

```bash
terraform -chdir=modules/aws/acm init -backend=false
terraform -chdir=modules/aws/acm test
```

---

<a id="pt-br"></a>

## Português

Módulo Terraform para provisionar certificados TLS no AWS Certificate Manager (ACM) com validação DNS automática opcional no Route53 e suporte a `region` inline (ideal para emitir certificados do CloudFront em `us-east-1` a partir de stacks em qualquer região).

### Recursos gerenciados

| Recurso | Descrição | Criação |
| --- | --- | --- |
| `aws_acm_certificate` | Solicita cada certificado ACM declarado em `var.certificates`. | Obrigatório (por item em `certificates`) |
| `aws_route53_record` | Cria registros DNS de validação no Route53. | Condicional (`route53_zone_id != null && validation_method == "DNS"`) |
| `aws_acm_certificate_validation` | Aguarda conclusão da validação DNS. | Condicional (`validate_certificate = true && route53_zone_id != null`) |

### Validações integradas

- `domain_name` não pode ser vazio; `validation_method` aceita `DNS` ou `EMAIL`; `key_algorithm` aceita `RSA_2048`, `EC_prime256v1` ou `EC_secp384r1`.
- `route53_zone_id` exige `validation_method = "DNS"`.

### Como usar

Veja exemplos prontos em:
- [examples/basic](examples/basic/main.tf) — Certificado regional sem automação Route53.
- [examples/complete](examples/complete/main.tf) — Certificados multi-região (CloudFront em `us-east-1` + ALB regional) com validação Route53.

### Requisitos

| Nome | Versão |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/aws` | `~> 6.75.0` |

### Inputs

| Nome | Tipo | Padrão | Descrição |
| --- | --- | --- | --- |
| `default_tags` | `map(string)` | `{}` | Tags padrão mescladas em todos os recursos AWS que suportam tags. |
| `certificates` | `map(object(...))` | `{}` | Mapa de certificados ACM e validação Route53 opcional. |

### Outputs

| Nome | Descrição |
| --- | --- |
| `certificates` | Mapa completo com metadados de cada certificado ACM (prioriza o ARN validado). |
| `arns` | Mapa com os ARNs validados (ou diretos) prontos para uso no ALB e CloudFront. |

### Testes

```bash
terraform -chdir=modules/aws/acm init -backend=false
terraform -chdir=modules/aws/acm test
```
