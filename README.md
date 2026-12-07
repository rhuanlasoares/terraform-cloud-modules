# terraform-cloud-modules

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Collection of reusable, tested Terraform modules for multi-cloud infrastructure (**AWS** and **GCP**), designed with declarative map-based configuration and built-in input validations.

### Available Modules

| Cloud | Module | Description | Documentation |
| --- | --- | --- | --- |
| AWS | `iam` | Customer Managed Policies, additive Role/Group policy attachments, and granular ARN-scoped Inline Policies. | [modules/aws/iam](modules/aws/iam/README.md) |
| AWS | `iam-role` | IAM Roles with declarative Trust Policies (Services, Cross-Account, OIDC) and optional EC2 Instance Profiles. | [modules/aws/iam-role](modules/aws/iam-role/README.md) |
| AWS | `network` | VPCs, Internet Gateway, Subnets, NAT Gateways (with EIP), and Route Tables/routes. | [modules/aws/network](modules/aws/network/README.md) |
| GCP | `iam` | Additive IAM bindings (`*_iam_member`) across general (projects, folders) and granular scopes (Artifact Registry, Secret Manager, Storage, Pub/Sub, Service Accounts). | [modules/gcp/iam](modules/gcp/iam/README.md) |
| GCP | `network` | VPCs, Subnets, Private Services Access (PSA), Cloud Routers, and Cloud NATs. | [modules/gcp/network](modules/gcp/network/README.md) |
| GCP | `service-account` | GCP Service Accounts with optional additive IAM bindings on each SA (Workload Identity / Impersonation). | [modules/gcp/service-account](modules/gcp/service-account/README.md) |

### Repository Structure

```text
terraform-cloud-modules/
└── modules/
    ├── aws/
    │   ├── iam/
    │   ├── iam-role/
    │   └── network/
    │       ├── examples/   # Ready-to-use examples (basic and complete)
    │       └── tests/      # Native unit tests (terraform test)
    └── gcp/
        ├── iam/
        ├── network/
        └── service-account/
            ├── examples/   # Ready-to-use examples (basic and complete)
            └── tests/      # Native unit tests (terraform test)
```

### Requirements

- Terraform `>= 1.7.0`
- `hashicorp/aws` provider `~> 6.0` (for AWS modules)
- `hashicorp/google` provider `~> 8.0` (for GCP modules)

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
# Run validation and tests for any module
terraform -chdir=modules/<cloud>/<module> init -backend=false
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
| AWS | `iam` | Customer Managed Policies, attachments aditivos em Roles/Groups e Inline Policies granulares por ARN. | [modules/aws/iam](modules/aws/iam/README.md#pt-br) |
| AWS | `iam-role` | IAM Roles com Trust Policies declarativas (Services, Cross-Account, OIDC) e Instance Profiles opcionais para EC2. | [modules/aws/iam-role](modules/aws/iam-role/README.md#pt-br) |
| AWS | `network` | VPCs, Internet Gateway, Subnets, NAT Gateways (com EIP) e Route Tables/rotas. | [modules/aws/network](modules/aws/network/README.md#pt-br) |
| GCP | `iam` | Bindings IAM aditivos (`*_iam_member`) em escopos gerais (projetos, pastas) e granulares (Artifact Registry, Secret Manager, Storage, Pub/Sub, Service Accounts). | [modules/gcp/iam](modules/gcp/iam/README.md#pt-br) |
| GCP | `network` | VPCs, Subnets, Private Services Access (PSA), Cloud Routers e Cloud NATs. | [modules/gcp/network](modules/gcp/network/README.md#pt-br) |
| GCP | `service-account` | Service Accounts no GCP com permissões IAM aditivas opcionais sobre cada SA (Workload Identity / Impersonation). | [modules/gcp/service-account](modules/gcp/service-account/README.md#pt-br) |

### Estrutura do repositório

```text
terraform-cloud-modules/
└── modules/
    ├── aws/
    │   ├── iam/
    │   ├── iam-role/
    │   └── network/
    │       ├── examples/   # Exemplos prontos (basic e complete)
    │       └── tests/      # Testes unitários nativos (terraform test)
    └── gcp/
        ├── iam/
        ├── network/
        └── service-account/
            ├── examples/   # Exemplos prontos (basic e complete)
            └── tests/      # Testes unitários nativos (terraform test)
```

### Requisitos

- Terraform `>= 1.7.0`
- Provider `hashicorp/aws` `~> 6.0` (para módulos AWS)
- Provider `hashicorp/google` `~> 8.0` (para módulos GCP)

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
# Execute validação e testes para qualquer módulo
terraform -chdir=modules/<cloud>/<modulo> init -backend=false
terraform -chdir=modules/<cloud>/<modulo> validate
terraform -chdir=modules/<cloud>/<modulo> test
```

### Licença

Distribuído sob a licença MIT. Veja [LICENSE](LICENSE) para mais detalhes.
