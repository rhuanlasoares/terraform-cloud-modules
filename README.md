# terraform-cloud-modules

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Collection of reusable, tested Terraform modules for multi-cloud infrastructure (**AWS** and **GCP**), designed with declarative map-based configuration and built-in input validations.

### Available Modules

| Cloud | Module | Description | Documentation |
| --- | --- | --- | --- |
| AWS | `acm` | ACM TLS certificates with optional Route53 DNS validation and inline multi-region support (`us-east-1` for CloudFront). | [modules/aws/acm](modules/aws/acm/README.md) |
| AWS | `alb` | Internal or Regional Application Load Balancers, IP Target Groups, HTTPS/redirect Listeners, Listener Rules, and Regional WAFv2 attachment. | [modules/aws/alb](modules/aws/alb/README.md) |
| AWS | `cloudfront` | CloudFront Distributions with VPC Origins (private connection to Internal ALBs), OAC, Security Response Headers, and WAFv2. | [modules/aws/cloudfront](modules/aws/cloudfront/README.md) |
| AWS | `ecs` | ECS Clusters, Service Connect namespaces, Task Definitions, Services (`exposure = "backend" \| "frontend"`), CloudWatch Logs, and Autoscaling. | [modules/aws/ecs](modules/aws/ecs/README.md) |
| AWS | `iam` | Customer Managed Policies, additive Role/Group policy attachments, and granular ARN-scoped Inline Policies. | [modules/aws/iam](modules/aws/iam/README.md) |
| AWS | `iam-role` | IAM Roles with declarative Trust Policies (Services, Cross-Account, OIDC) and optional EC2 Instance Profiles. | [modules/aws/iam-role](modules/aws/iam-role/README.md) |
| AWS | `network` | VPCs, Internet Gateway, Subnets, NAT Gateways (with EIP), and Route Tables/routes. | [modules/aws/network](modules/aws/network/README.md) |
| AWS | `security-group` | Security Groups with decoupled ingress/egress rules (`aws_vpc_security_group_*_rule`) and SG chaining via `referenced_sg_key`. | [modules/aws/security-group](modules/aws/security-group/README.md) |
| AWS | `waf` | AWS WAFv2 Web ACLs (`CLOUDFRONT` and `REGIONAL`) and IP Sets with Managed Rules, Rate Limiting, and Geo/IP filtering. | [modules/aws/waf](modules/aws/waf/README.md) |
| GCP | `application-lb` | Serverless NEGs, Global External ALBs (Managed SSL, Cloud Armor, HTTP→HTTPS redirect, CDN/IAP), and Regional Internal ALBs. | [modules/gcp/application-lb](modules/gcp/application-lb/README.md) |
| GCP | `cloud-armor` | Google Cloud Armor security policies with preconfigured OWASP WAF rules, rate limiting, IP/CEL filters, and Adaptive Protection. | [modules/gcp/cloud-armor](modules/gcp/cloud-armor/README.md) |
| GCP | `cloud-run` | Cloud Run v2 services (`exposure = "backend" \| "frontend"`), Direct VPC Egress, probes, Secret Manager refs, and IAM invoker bindings. | [modules/gcp/cloud-run](modules/gcp/cloud-run/README.md) |
| GCP | `firewall` | VPC Firewall Rules (`INGRESS`/`EGRESS`, `allow`/`deny`) for Direct VPC Egress and internal LB proxy ranges. | [modules/gcp/firewall](modules/gcp/firewall/README.md) |
| GCP | `iam` | Additive IAM bindings (`*_iam_member`) across general (projects, folders) and granular scopes (Artifact Registry, Secret Manager, Storage, Pub/Sub, Service Accounts). | [modules/gcp/iam](modules/gcp/iam/README.md) |
| GCP | `network` | VPCs, Subnets (including Proxy-Only Subnets), Private Services Access (PSA), Cloud Routers, and Cloud NATs. | [modules/gcp/network](modules/gcp/network/README.md) |
| GCP | `service-account` | GCP Service Accounts with optional additive IAM bindings on each SA (Workload Identity / Impersonation). | [modules/gcp/service-account](modules/gcp/service-account/README.md) |

### Repository Structure

```text
terraform-cloud-modules/
└── modules/
    ├── aws/
    │   ├── acm/
    │   ├── alb/
    │   ├── cloudfront/
    │   ├── ecs/
    │   ├── iam/
    │   ├── iam-role/
    │   ├── network/
    │   ├── security-group/
    │   └── waf/
    │       ├── examples/   # Ready-to-use examples (basic and complete)
    │       └── tests/      # Native unit tests (terraform test)
    └── gcp/
        ├── application-lb/
        ├── cloud-armor/
        ├── cloud-run/
        ├── firewall/
        ├── iam/
        ├── network/
        └── service-account/
            ├── examples/   # Ready-to-use examples (basic and complete)
            └── tests/      # Native unit tests (terraform test)
```

### Requirements & Versioning

| Tool / Provider | Constraint | Notes |
| --- | --- | --- |
| `terraform` | `= 1.14.7` | Exact CLI version pinned across all modules, `examples/`, and [ci.yml](.github/workflows/ci.yml). |
| `hashicorp/aws` | `~> 6.75.0` | Accepts `6.75.x` patch releases for AWS modules. |
| `hashicorp/google` | `~> 8.12.0` | Accepts `8.12.x` patch releases for GCP modules. |

> **Versioning notes:**
> - **Exact Terraform CLI version (`= 1.14.7`)**: Modules and examples require Terraform `1.14.7` (matching the CI runner). Running with another CLI version (e.g., `1.17.x`) will fail `required_version` checks unless you switch your CLI via `tfenv`/`asdf` or update the constraint.
> - **Patch-level provider constraints (`~> 6.75.0` / `~> 8.12.0`)**: The pessimistic operator `~>` with three segments locks the minor version (`6.75.x` on AWS, `8.12.x` on GCP) and only allows patch updates. If a local `.terraform.lock.hcl` points to an older version, run `terraform init -backend=false -upgrade` when testing.
> - **No internal `provider` blocks**: Modules only declare `required_version` and `required_providers` — configure `provider "aws"` / `provider "google"` in your root module.

### Usage

Modules do not declare `provider` blocks internally — configure the provider in your root module and reference the desired module via Git (pinning a release tag with `?ref=vX.Y.Z` is recommended):

```hcl
module "aws_network" {
  source = "git::https://github.com/rhuanlasoares/terraform-cloud-modules.git//modules/aws/network?ref=v1.0.0"

  default_tags = {
    managed_by = "terraform"
  }

  networks = {
    # See the module README or examples/ for the full schema
  }
}
```

### Validation and Tests

Tests use Terraform's native `mock_provider` and can be run without cloud credentials:

```bash
# Run validation and tests for any module (add -upgrade if refreshing a local lockfile)
terraform -chdir=modules/<cloud>/<module> init -backend=false -upgrade
terraform -chdir=modules/<cloud>/<module> validate
terraform -chdir=modules/<cloud>/<module> test
```

### License

Distributed under the MIT License. See [LICENSE](LICENSE) for details.

---

<a id="pt-br"></a>

## Português

Coleção de módulos Terraform reutilizáveis e testados para provisionamento de infraestrutura multi-cloud (**AWS** e **GCP**), projetados com configuração declarativa baseada em mapas e validações integradas.

### Módulos disponíveis

| Cloud | Módulo | Descrição | Documentação |
| --- | --- | --- | --- |
| AWS | `acm` | Certificados TLS ACM com validação DNS opcional no Route53 e suporte multi-região inline (`us-east-1` para CloudFront). | [modules/aws/acm](modules/aws/acm/README.md#pt-br) |
| AWS | `alb` | Application Load Balancers (internos ou regionais), Target Groups IP, Listeners HTTPS/redirect, Listener Rules e WAFv2 Regional opcional. | [modules/aws/alb](modules/aws/alb/README.md#pt-br) |
| AWS | `cloudfront` | Distribuições CloudFront com VPC Origins (conexão privada com ALB interno), OAC, Security Response Headers e WAFv2. | [modules/aws/cloudfront](modules/aws/cloudfront/README.md#pt-br) |
| AWS | `ecs` | Clusters ECS, namespaces Service Connect, Task Definitions, Serviços (`exposure = "backend" \| "frontend"`), CloudWatch Logs e Autoscaling. | [modules/aws/ecs](modules/aws/ecs/README.md#pt-br) |
| AWS | `iam` | Customer Managed Policies, attachments aditivos em Roles/Groups e Inline Policies granulares por ARN. | [modules/aws/iam](modules/aws/iam/README.md#pt-br) |
| AWS | `iam-role` | IAM Roles com Trust Policies declarativas (Services, Cross-Account, OIDC) e Instance Profiles opcionais para EC2. | [modules/aws/iam-role](modules/aws/iam-role/README.md#pt-br) |
| AWS | `network` | VPCs, Internet Gateway, Subnets, NAT Gateways (com EIP) e Route Tables/rotas. | [modules/aws/network](modules/aws/network/README.md#pt-br) |
| AWS | `security-group` | Security Groups com regras desacopladas (`aws_vpc_security_group_*_rule`) e encadeamento via `referenced_sg_key`. | [modules/aws/security-group](modules/aws/security-group/README.md#pt-br) |
| AWS | `waf` | Web ACLs do AWS WAFv2 (`CLOUDFRONT` e `REGIONAL`) e IP Sets com Managed Rules, Rate Limiting e filtros Geo/IP. | [modules/aws/waf](modules/aws/waf/README.md#pt-br) |
| GCP | `application-lb` | Serverless NEGs, Global External ALBs (Managed SSL, Cloud Armor, redirect HTTP→HTTPS, CDN/IAP) e Regional Internal ALBs. | [modules/gcp/application-lb](modules/gcp/application-lb/README.md#pt-br) |
| GCP | `cloud-armor` | Políticas de segurança Cloud Armor com regras WAF OWASP, Rate Limiting, filtros IP/CEL e Adaptive Protection. | [modules/gcp/cloud-armor](modules/gcp/cloud-armor/README.md#pt-br) |
| GCP | `cloud-run` | Serviços Cloud Run v2 (`exposure = "backend" \| "frontend"`), Direct VPC Egress, probes, Secret Manager refs e IAM invoker bindings. | [modules/gcp/cloud-run](modules/gcp/cloud-run/README.md#pt-br) |
| GCP | `firewall` | Regras de Cloud Firewall (`INGRESS`/`EGRESS`, `allow`/`deny`) para Direct VPC Egress e subnets proxy-only. | [modules/gcp/firewall](modules/gcp/firewall/README.md#pt-br) |
| GCP | `iam` | Bindings IAM aditivos (`*_iam_member`) em escopos gerais (projetos, pastas) e granulares (Artifact Registry, Secret Manager, Storage, Pub/Sub, Service Accounts). | [modules/gcp/iam](modules/gcp/iam/README.md#pt-br) |
| GCP | `network` | VPCs, Subnets (incluindo Proxy-Only Subnets), Private Services Access (PSA), Cloud Routers e Cloud NATs. | [modules/gcp/network](modules/gcp/network/README.md#pt-br) |
| GCP | `service-account` | Service Accounts no GCP com permissões IAM aditivas opcionais sobre cada SA (Workload Identity / Impersonation). | [modules/gcp/service-account](modules/gcp/service-account/README.md#pt-br) |

### Estrutura do repositório

```text
terraform-cloud-modules/
└── modules/
    ├── aws/
    │   ├── acm/
    │   ├── alb/
    │   ├── cloudfront/
    │   ├── ecs/
    │   ├── iam/
    │   ├── iam-role/
    │   ├── network/
    │   ├── security-group/
    │   └── waf/
    │       ├── examples/   # Exemplos prontos (basic e complete)
    │       └── tests/      # Testes unitários nativos (terraform test)
    └── gcp/
        ├── application-lb/
        ├── cloud-armor/
        ├── cloud-run/
        ├── firewall/
        ├── iam/
        ├── network/
        └── service-account/
            ├── examples/   # Exemplos prontos (basic e complete)
            └── tests/      # Testes unitários nativos (terraform test)
```

### Requisitos e Versionamento

| Ferramenta / Provider | Restrição | Observações |
| --- | --- | --- |
| `terraform` | `= 1.14.7` | Versão exata da CLI fixada em todos os módulos, `examples/` e no [ci.yml](.github/workflows/ci.yml). |
| `hashicorp/aws` | `~> 6.75.0` | Aceita apenas atualizações de patch (`6.75.x`) nos módulos AWS. |
| `hashicorp/google` | `~> 8.12.0` | Aceita apenas atualizações de patch (`8.12.x`) nos módulos GCP. |

> **Notas sobre versionamento:**
> - **Versão exata do Terraform (`= 1.14.7`)**: Todos os módulos e exemplos exigem exatamente o Terraform `1.14.7` (mesma versão do runner de CI). Executar com outra versão da CLI gera erro de `Unsupported Terraform Core version`, a menos que você alterne a versão local (`tfenv`/`asdf`) ou ajuste o `required_version`.
> - **Restrições por patch nos providers (`~> 6.75.0` / `~> 8.12.0`)**: O operador `~>` com três dígitos trava a versão minor (`6.75.x` na AWS e `8.12.x` no GCP), permitindo apenas patches. Se houver um `.terraform.lock.hcl` antigo localmente, use `terraform init -backend=false -upgrade` ao testar.
> - **Sem blocos `provider` internos**: Os módulos declaram apenas `required_version` e `required_providers` — configure `provider "aws"` e `provider "google"` no módulo raiz.

### Como consumir um módulo

Os módulos não declaram blocos `provider` internamente — configure o provider no seu módulo raiz e referencie o módulo desejado via Git (recomenda-se fixar uma tag/versão com `?ref=vX.Y.Z`):

```hcl
module "aws_network" {
  source = "git::https://github.com/rhuanlasoares/terraform-cloud-modules.git//modules/aws/network?ref=v1.0.0"

  default_tags = {
    managed_by = "terraform"
  }

  networks = {
    # Veja o README do módulo ou examples/ para a estrutura completa
  }
}
```

### Validação e testes

Os testes utilizam `mock_provider` nativo do Terraform e podem ser executados sem credenciais de nuvem:

```bash
# Execute validação e testes para qualquer módulo (use -upgrade se já houver lockfile local)
terraform -chdir=modules/<cloud>/<modulo> init -backend=false -upgrade
terraform -chdir=modules/<cloud>/<modulo> validate
terraform -chdir=modules/<cloud>/<modulo> test
```

### Licença

Distribuído sob a licença MIT. Veja [LICENSE](LICENSE) para mais detalhes.
