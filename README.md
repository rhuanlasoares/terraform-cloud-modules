# terraform-cloud-modules

Coleção de módulos Terraform reutilizáveis e testados para provisionamento de infraestrutura multi-cloud (**AWS** e **GCP**), projetados com configuração declarativa baseada em mapas e validações integradas.

## Módulos disponíveis

| Cloud | Módulo | Descrição | Documentação |
| --- | --- | --- | --- |
| AWS | `network` | VPCs, Internet Gateway, Subnets, NAT Gateways (com EIP) e Route Tables/rotas. | [modules/aws/network](modules/aws/network/README.md) |
| GCP | `network` | VPCs, Subnets, Private Services Access (PSA), Cloud Routers e Cloud NATs. | [modules/gcp/network](modules/gcp/network/README.md) |

## Estrutura do repositório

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

## Requisitos

- Terraform `>= 1.7.0`
- Provider `hashicorp/aws` `~> 6.0` (para módulos AWS)
- Provider `hashicorp/google` `~> 8.0` (para módulos GCP)

## Como consumir um módulo

Os módulos não declaram blocos `provider` internamente — configure o provider no seu módulo raiz e referencie o módulo desejado via Git (recomendado fixar uma tag/versão com `?ref=vX.Y.Z`):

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

## Validação e testes

Os testes utilizam `mock_provider` nativo do Terraform e podem ser executados sem credenciais de nuvem:

```bash
# AWS Network
terraform -chdir=modules/aws/network init -backend=false
terraform -chdir=modules/aws/network test

# GCP Network
terraform -chdir=modules/gcp/network init -backend=false
terraform -chdir=modules/gcp/network test
```

## Licença

Distribuído sob a licença MIT. Veja [LICENSE](LICENSE) para mais detalhes.
