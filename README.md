# terraform-cloud-modules

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Collection of reusable, tested Terraform modules for multi-cloud infrastructure (**AWS** and **GCP**), designed with declarative map-based configuration and built-in input validations.

### Available Modules

| Cloud | Module | Description | Documentation |
| --- | --- | --- | --- |
| AWS | `network` | VPCs, Internet Gateway, Subnets, NAT Gateways (with EIP), and Route Tables/routes. | [modules/aws/network](modules/aws/network/README.md) |
| GCP | `network` | VPCs, Subnets, Private Services Access (PSA), Cloud Routers, and Cloud NATs. | [modules/gcp/network](modules/gcp/network/README.md) |

### Repository Structure

```text
terraform-cloud-modules/
└── modules/
    ├── aws/
    │   └── network/
    │       ├── examples/   # Ready-to-use examples (basic and complete)
    │       └── tests/      # Native unit tests (terraform test)
    └── gcp/
        └── network/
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
  source = "git::https://github.com/<your-username>/terraform-cloud-modules.git//modules/aws/network?ref=v1.0.0"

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
# AWS Network
terraform -chdir=modules/aws/network init -backend=false
terraform -chdir=modules/aws/network test

# GCP Network
terraform -chdir=modules/gcp/network init -backend=false
terraform -chdir=modules/gcp/network test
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
| AWS | `network` | VPCs, Internet Gateway, Subnets, NAT Gateways (com EIP) e Route Tables/rotas. | [modules/aws/network](modules/aws/network/README.md#pt-br) |
| GCP | `network` | VPCs, Subnets, Private Services Access (PSA), Cloud Routers e Cloud NATs. | [modules/gcp/network](modules/gcp/network/README.md#pt-br) |

### Estrutura do repositório

```text
terraform-cloud-modules/
└── modules/
    ├── aws/
    │   └── network/
    │       ├── examples/   # Exemplos prontos (basic e complete)
    │       └── tests/      # Testes unitários nativos (terraform test)
    └── gcp/
        └── network/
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
  source = "git::https://github.com/<seu-usuario>/terraform-cloud-modules.git//modules/aws/network?ref=v1.0.0"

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
# AWS Network
terraform -chdir=modules/aws/network init -backend=false
terraform -chdir=modules/aws/network test

# GCP Network
terraform -chdir=modules/gcp/network init -backend=false
terraform -chdir=modules/gcp/network test
```

### Licença

Distribuído sob a licença MIT. Veja [LICENSE](LICENSE) para mais detalhes.
