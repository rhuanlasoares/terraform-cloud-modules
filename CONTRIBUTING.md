# Contributing

[English](#en) | [Português](#pt-br)

---

<a id="en"></a>

## English

Contributions are welcome! Follow the guidelines below to keep modules consistent, clean, and easy to maintain.

### How to Contribute

1. Fork this repository and create a branch from `main` (e.g., `feat/aws-eks-module` or `fix/gcp-nat-validation`).
2. Follow the repository layout:
   - Place modules under `modules/<cloud>/<module-name>/`.
   - Include `main.tf`, `variables.tf`, `outputs.tf`, `versions.tf`, `README.md`, `examples/`, and `tests/`.
3. Keep modules reusable:
   - Declare only `required_version` and `required_providers` inside modules — do **not** declare `provider` blocks inside reusable modules (put them in `examples/` instead).
   - Use compatible provider version constraints (e.g., `~> 6.0`), not exact pins.
   - Do not commit `.terraform/`, `.terraform.lock.hcl`, `.tfstate`, or `.tfvars` files.
4. Run checks locally before opening a Pull Request:
   ```bash
   terraform fmt -recursive
   terraform -chdir=modules/<cloud>/<module> init -backend=false
   terraform -chdir=modules/<cloud>/<module> validate
   terraform -chdir=modules/<cloud>/<module> test
   ```
5. Open a Pull Request targeting `main` describing what changed and why. CI will automatically run formatting, validation, and tests.

---

<a id="pt-br"></a>

## Português

Contribuições são bem-vindas! Siga as diretrizes abaixo para manter os módulos consistentes, limpos e fáceis de manter.

### Como contribuir

1. Faça um **fork** deste repositório e crie uma branch a partir da `main` (ex.: `feat/aws-eks-module` ou `fix/gcp-nat-validation`).
2. Siga a estrutura do repositório:
   - Organize os módulos em `modules/<cloud>/<nome-do-modulo>/`.
   - Inclua `main.tf`, `variables.tf`, `outputs.tf`, `versions.tf`, `README.md`, `examples/` e `tests/`.
3. Mantenha os módulos reutilizáveis:
   - Declare apenas `required_version` e `required_providers` dentro dos módulos — **não** declare blocos `provider` dentro dos módulos (deixe-os apenas em `examples/`).
   - Use faixas compatíveis de versão de provider (ex.: `~> 6.0`), evitando travar versão exata.
   - Não faça commit de `.terraform/`, `.terraform.lock.hcl`, `.tfstate` ou `.tfvars`.
4. Execute as verificações localmente antes de abrir o Pull Request:
   ```bash
   terraform fmt -recursive
   terraform -chdir=modules/<cloud>/<modulo> init -backend=false
   terraform -chdir=modules/<cloud>/<modulo> validate
   terraform -chdir=modules/<cloud>/<modulo> test
   ```
5. Abra um Pull Request apontando para `main` explicando o que foi alterado e o motivo. O CI executará automaticamente a checagem de formatação, validação e testes.
