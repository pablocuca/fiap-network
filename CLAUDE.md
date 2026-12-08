# Contexto do projeto fiap-network

Labs do FIAP MBA — Arquitetura de Network e Segurança (PDF `FIAP-Network Architec_Security v14 01-04-2026.pdf`) em Terraform, na conta AWS própria (sem AWS Academy). Objetivo: subir/destruir cada lab de forma independente, com custo controlado.

## Convenções (manter)
- Terraform `>= 1.5.0`, provider `hashicorp/aws ~> 5.0`, região padrão `us-east-1` via `var.aws_region`.
- Cada pasta em `labs/` é um root module independente, com state local próprio: `versions.tf`, `variables.tf`, `main.tf`, `outputs.tf`, `README.md`, `terraform.tfvars.example`.
- Tags: `default_tags` no provider (`Project = var.project`, `Lab = "<pasta>"`) + `Name` em cada recurso, com nomes do PDF (`FIAP-...`).
- Sem IDs fixos: os labs acham recursos anteriores por data source — VPC por tag `Name=FIAP-VPC` + `Project=fiap-network`, subnets por tag `Tier=public|private`, ALB por nome `FIAP-PUBLIC-LB-1`.
- `allowed_ssh_cidr` é obrigatório (sem default) para não abrir SSH a `0.0.0.0/0`.
- `.gitignore` cobre tfstate, tfvars (exceto `.example`), `*.pem/*.key/*.crt/*.ovpn`, `.build/`.
- Não commitar `.terraform.lock.hcl` gerado só para uma plataforma; se for versionar, gerar com `terraform providers lock -platform=darwin_arm64 -platform=linux_amd64`.
- Documentação e mensagens de commit em português; commits por etapa.

## Dependências entre labs
`lab-01-02` é a base de todos. `lab-03-04` (ALB) é base de `lab-05-cloudfront` e `lab-06-waf`. `lab-07`, `lab-08` e `lab-09` dependem só do `lab-01-02`. Destruir na ordem inversa.

## Decisões tomadas
- Subnets: públicas `10.0.1.0/24`, `10.0.2.0/24`; privadas `10.0.3.0/24`, `10.0.4.0/24` (deduzido; ajustar se o PDF divergir — CIDRs são variáveis).
- NAT Gateway desligado por padrão (`enable_nat_gateway`), ASG em subnets públicas por padrão (`instance_subnet_tier`).
- Lab 03-04: `FIAP-PUBLIC-TG` no `/`, `FIAP-APP-TG` em `/app/*`; ASG 2–4 com target tracking CPU 50%; `stress` = symlink para `stress-ng`.
- Lab 06: WAF `REGIONAL` no ALB (IP set, rate limit 429, paths sensíveis, managed rules).
- Lab 07: Lambda `FIAP-LF-PORTSCAN` isola a instância trocando SGs por `FIAP-QUARANTINE-SG` (ou stop/none); IAM restrito a instâncias com `Project=fiap-network`. Flags `create_guardduty_detector` / `enable_securityhub` para contas onde já estão ativos.
- Lab 08: regras efêmeras ligáveis por variável para demonstrar NACL stateless.
- Lab 09: por padrão gera PKI com provider `tls`, importa no ACM e grava o `.ovpn` (chaves no tfstate — só lab); alternativa easy-rsa documentada. Associa 1 subnet por padrão (custo).
- `governance/budget`: AWS Budgets US$ 10/mês com alertas.

## Status
- Todo o código passou em `terraform fmt` e `terraform validate`; **ainda não houve `plan`/`apply` real** na conta AWS.
- Próximo passo: `labs/lab-01-02-base-vpc-ec2` → `terraform init && terraform plan && terraform apply`, testar, `destroy`; depois seguir os demais labs corrigindo o que aparecer.

## Custos (lembrar o usuário)
NAT Gateway e Client VPN cobram por hora mesmo ociosos; WAF cobra por Web ACL/regra. Sempre `terraform destroy` ao fim da sessão.
