# AWS ECS Module

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Terraform module to provision Amazon ECS Clusters, Cloud Map HTTP namespaces (Service Connect), CloudWatch Log Groups, Task Definitions, ECS Services, and Application Auto Scaling through `clusters` and `services` maps.

Every service requires an explicit `exposure` flag (`"backend"` or `"frontend"`):
- **`exposure = "backend"`**: Strictly internal (`assign_public_ip = false`, private subnets, optional ECS Service Connect or Internal ALB).
- **`exposure = "frontend"`**: Containers remain strictly internal (`assign_public_ip = false` enforced in private subnets), and **must** register with an Application Load Balancer Target Group so external traffic passes through a secure edge layer (Internal ALB + CloudFront VPC Origin + WAFv2, or Regional ALB + HTTPS + WAFv2).

### Managed Resources

| Resource | Description | Creation |
| --- | --- | --- |
| `aws_service_discovery_http_namespace` | Creates an HTTP namespace for ECS Service Connect. | Optional (`clusters.*.service_connect_namespace`) |
| `aws_ecs_cluster` | Creates each ECS Cluster with Container Insights settings. | Optional (`clusters`) |
| `aws_ecs_cluster_capacity_providers` | Configures Fargate/EC2 capacity providers and default strategy. | Optional (`clusters`) |
| `aws_cloudwatch_log_group` | Creates a log group per container with configurable retention and KMS. | Required (per container in `services`) |
| `aws_ecs_task_definition` | Creates Fargate/EC2 task definitions with `awsvpc` networking. | Required (per entry in `services`) |
| `aws_ecs_service` | Creates ECS services with circuit breaker, private networking, and optional Service Connect / ALB integration. | Required (per entry in `services`) |
| `aws_appautoscaling_target` / `aws_appautoscaling_policy` | Target tracking autoscaling on CPU and/or memory utilization. | Optional (`services.*.autoscaling`) |

### Built-in Validations

- `exposure` must be `"backend"` or `"frontend"`.
- `network.assign_public_ip` must always be `false` (both `backend` and `frontend` run privately).
- Services with `exposure = "frontend"` require at least one `load_balancers` entry targeting a declared container and port.
- Every service references either `cluster_key` (declared in `var.clusters`) or an external `cluster_arn`.
- Validates Fargate CPU/memory combinations, CloudWatch Logs retention periods, Service Connect `port_name` references, and autoscaling bounds.

### Usage

See ready-to-use examples:
- [examples/basic](examples/basic/main.tf) — Internal backend service.
- [examples/complete](examples/complete/main.tf) — Cluster with Service Connect, internal backend API, and ALB-backed frontend service with autoscaling.

### Requirements

| Name | Version |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/aws` | `~> 6.75.0` |

### Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `default_tags` | `map(string)` | `{}` | Default tags merged into all taggable AWS resources. |
| `clusters` | `map(object(...))` | `{}` | Map of ECS Clusters, capacity providers, and optional Service Connect namespaces. |
| `services` | `map(object(...))` | `{}` | Map of ECS Services with `exposure` (`"backend"` or `"frontend"`), containers, networking, and autoscaling. |

### Outputs

| Name | Description |
| --- | --- |
| `clusters` | Map with metadata (`id`, `arn`, `name`) for each ECS Cluster. |
| `service_connect_namespace_arns` | Map of Cloud Map namespace ARNs created per cluster. |
| `services` | Map with metadata (`id`, `name`, `cluster`, `task_definition_arn`, `exposure`) for each ECS Service. |
| `task_definition_arns` | Map of Task Definition ARNs. |
| `log_group_names` | Map of CloudWatch Log Group names (`<service>|<container>`). |

### Tests

```bash
terraform -chdir=modules/aws/ecs init -backend=false
terraform -chdir=modules/aws/ecs test
```

---

<a id="pt-br"></a>

## Português

Módulo Terraform para provisionar Clusters ECS, namespaces HTTP do Cloud Map (Service Connect), CloudWatch Log Groups, Task Definitions, Serviços ECS e Application Auto Scaling usando mapas (`clusters` e `services`).

Todo serviço exige a flag `exposure` (`"backend"` ou `"frontend"`):
- **`exposure = "backend"`**: Estritamente interno (`assign_public_ip = false` em subnets privadas, comunicação via ECS Service Connect ou ALB Interno).
- **`exposure = "frontend"`**: O container permanece interno (`assign_public_ip = false` validado em subnets privadas), e **exige** vínculo com Target Group de ALB para ser exposto com segurança pela borda (ALB Interno + CloudFront VPC Origin + WAFv2, ou ALB Regional + HTTPS + WAFv2).

### Recursos gerenciados

| Recurso | Descrição | Criação |
| --- | --- | --- |
| `aws_service_discovery_http_namespace` | Cria namespace HTTP no Cloud Map para Service Connect. | Opcional (`clusters.*.service_connect_namespace`) |
| `aws_ecs_cluster` | Cria cada Cluster ECS com Container Insights configurável. | Opcional (`clusters`) |
| `aws_ecs_cluster_capacity_providers` | Configura capacity providers (`FARGATE`, `FARGATE_SPOT`, etc.) e estratégia padrão. | Opcional (`clusters`) |
| `aws_cloudwatch_log_group` | Cria um Log Group por container com retenção e KMS opcionais. | Obrigatório (por container em `services`) |
| `aws_ecs_task_definition` | Cria Task Definitions (`awsvpc`, environment, secrets, health checks). | Obrigatório (por item em `services`) |
| `aws_ecs_service` | Cria Serviços ECS com circuit breaker, rede privada e integração ALB / Service Connect. | Obrigatório (por item em `services`) |
| `aws_appautoscaling_target` / `aws_appautoscaling_policy` | Escalonamento automático por CPU e/ou memória. | Opcional (`services.*.autoscaling`) |

### Validações integradas

- `exposure` aceita apenas `"backend"` ou `"frontend"`.
- `network.assign_public_ip` deve ser sempre `false` (tanto `backend` quanto `frontend` ficam internos).
- Serviços com `exposure = "frontend"` exigem ao menos um item em `load_balancers` apontando para container e porta declarados.
- Cada serviço referencia `cluster_key` (em `var.clusters`) ou `cluster_arn` externo.
- Valida combinações Fargate, retenção de logs, referências de `port_name` no Service Connect e limites de autoscaling.

### Como usar

Veja exemplos prontos em:
- [examples/basic](examples/basic/main.tf) — Serviço backend interno básico.
- [examples/complete](examples/complete/main.tf) — Cluster com Service Connect, API backend interna e frontend vinculado a ALB com autoscaling.

### Requisitos

| Nome | Versão |
| --- | --- |
| `terraform` | `= 1.14.7` |
| `hashicorp/aws` | `~> 6.75.0` |

### Inputs

| Nome | Tipo | Padrão | Descrição |
| --- | --- | --- | --- |
| `default_tags` | `map(string)` | `{}` | Tags padrão mescladas nos recursos AWS com suporte a tags. |
| `clusters` | `map(object(...))` | `{}` | Mapa de Clusters ECS, capacity providers e namespaces Service Connect opcionais. |
| `services` | `map(object(...))` | `{}` | Mapa de Serviços ECS com `exposure` (`"backend"` ou `"frontend"`), containers, rede e autoscaling. |

### Outputs

| Nome | Descrição |
| --- | --- |
| `clusters` | Mapa completo (`id`, `arn`, `name`) de cada Cluster ECS. |
| `service_connect_namespace_arns` | Mapa com os ARNs dos namespaces Cloud Map criados por cluster. |
| `services` | Mapa completo (`id`, `name`, `cluster`, `task_definition_arn`, `exposure`) de cada Serviço ECS. |
| `task_definition_arns` | Mapa com os ARNs das Task Definitions criadas. |
| `log_group_names` | Mapa com os nomes dos Log Groups (`<servico>|<container>`). |

### Testes

```bash
terraform -chdir=modules/aws/ecs init -backend=false
terraform -chdir=modules/aws/ecs test
```
