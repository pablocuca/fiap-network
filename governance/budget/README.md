# Governança — AWS Budgets

Orçamento mensal `FIAP-NETWORK-MONTHLY` (padrão US$ 10) com alertas por e-mail em 50% e 80% do gasto real e 100% do previsto. **Aplique uma vez e deixe ativo** (os 2 primeiros budgets da conta são gratuitos).

```bash
cp terraform.tfvars.example terraform.tfvars
terraform init && terraform apply
```
