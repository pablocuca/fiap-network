# fiap-network

Laboratórios práticos do **FIAP MBA — Arquitetura de Network e Segurança** reproduzidos com **Terraform** em conta AWS própria (sem AWS Academy). Cada lab é um diretório independente com seu próprio state: suba só o que for estudar e destrua ao final.

## Estrutura

```
fiap-network/
├── governance/budget/           # AWS Budgets (aplicar uma vez e manter)
└── labs/
    ├── lab-01-02-base-vpc-ec2/  # VPC, IGW, subnets, RTs, NAT (opcional), SG, EC2 httpd
    ├── lab-03-04-alb-asg/       # Target Groups, ALB multi-AZ, Launch Template, ASG
    ├── lab-05-cloudfront/       # CloudFront na frente do ALB
    ├── lab-06-waf/              # WAF Web ACL (IP set, rate limit, paths, managed rules)
    ├── lab-07-threat-response/  # GuardDuty, Security Hub, EventBridge + Lambda FIAP-LF-PORTSCAN
    ├── lab-08-nacl/             # NACLs stateless (inbound/outbound/efêmeras)
    └── lab-09-client-vpn/       # Client VPN Endpoint + certificados + .ovpn
```

## Dependências entre labs

```
lab-01-02 ──┬──▶ lab-03-04 ──┬──▶ lab-05-cloudfront
            │                └──▶ lab-06-waf
            ├──▶ lab-07-threat-response
            ├──▶ lab-08-nacl
            └──▶ lab-09-client-vpn
```
Os labs encontram os recursos anteriores dinamicamente (VPC pela tag `Name=FIAP-VPC` + `Project=fiap-network`, subnets pela tag `Tier`, ALB pelo nome `FIAP-PUBLIC-LB-1`) — nenhum ID é fixado no código. **Destrua na ordem inversa.**

## Pré-requisitos
- Terraform `>= 1.5.0`, AWS CLI v2 autenticado (`aws sts get-caller-identity`).
- Seu IP público para `allowed_ssh_cidr`: `echo "$(curl -s https://checkip.amazonaws.com)/32"`.

## Fluxo padrão
```bash
cd labs/lab-01-02-base-vpc-ec2
cp terraform.tfvars.example terraform.tfvars   # edite
terraform init
terraform plan
terraform apply
# ... testes do README do lab ...
terraform destroy
```

## Convenções
- Provider `hashicorp/aws ~> 5.0`, região padrão `us-east-1` (`aws_region`).
- Tags padrão via `default_tags`: `Project = "fiap-network"`, `Lab = "<pasta>"`, além de `Name` em cada recurso.
- Arquivos sensíveis (`*.tfstate`, `*.tfvars`, `*.pem`, `*.key`, `*.crt`, `*.ovpn`) estão no `.gitignore`.

## Custos ⚠️

| Recurso | Lab | Cobrança aproximada (us-east-1) |
|---|---|---|
| NAT Gateway | 01-02 (opcional) | ~US$ 0,045/h + US$ 0,045/GB |
| IPv4 público | todos com EC2/ALB | ~US$ 0,005/h por IP |
| ALB | 03-04 | ~US$ 0,0225/h + LCU |
| WAF | 06 | US$ 5/mês Web ACL + US$ 1/mês por regra (rateado) |
| GuardDuty / Security Hub | 07 | trial 30 dias, depois por volume |
| Client VPN | 09 | ~US$ 0,10/h por subnet associada + US$ 0,05/h por conexão |

1. Suba só o bloco em estudo e rode `terraform destroy` ao terminar a sessão.
2. Mantenha o orçamento de `governance/budget` (US$ 5–10) com alertas por e-mail.
3. Após cada sessão, confira *Billing > Bills* e o *Tag Editor* filtrando `Project=fiap-network`:
   ```bash
   aws resourcegroupstaggingapi get-resources --tag-filters Key=Project,Values=fiap-network \
     --query 'ResourceTagMappingList[].ResourceARN'
   ```
