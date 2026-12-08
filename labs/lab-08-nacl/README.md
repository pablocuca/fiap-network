# Lab #8 — Network ACLs (stateless)

Cria `FIAP-PUBLIC-NACL` (ou `FIAP-PRIVATE-NACL`) e associa às subnets do tier escolhido do lab-01-02.

| Dir | # | Regra | Variável |
|---|---|---|---|
| IN | 50 | DENY tudo de `denied_cidr` | `denied_cidr` |
| IN | 100 | 80/TCP de 0.0.0.0/0 | `allow_http_inbound` |
| IN | 110 | 22/TCP de `allowed_ssh_cidr` | — |
| IN | 120 | ICMP de `allowed_ssh_cidr` | — |
| IN | 130 | Tudo do CIDR da VPC | — |
| IN | 200 | 1024–65535/TCP (retorno de dnf/curl) | `allow_ephemeral_inbound` |
| OUT | 100/110 | 80 e 443/TCP | — |
| OUT | 120 | ICMP para `allowed_ssh_cidr` | — |
| OUT | 130 | Tudo para a VPC | — |
| OUT | 200 | 1024–65535/TCP (resposta aos clientes) | `allow_ephemeral_outbound` |
| * | `*` | DENY implícito | — |

## Pré-requisitos
`lab-01-02` aplicado com a `FIAP-WWW-TESTE` na subnet pública (os testes também funcionam com o ALB do lab-03-04).

## Aplicar
```bash
cp terraform.tfvars.example terraform.tfvars
terraform init && terraform plan && terraform apply
```

## Testar (comparar NACL × Security Group)
```bash
IP=$(terraform -chdir=../lab-01-02-base-vpc-ec2 output -raw www_public_ip)
curl -m 5 -s -o /dev/null -w '%{http_code}\n' http://$IP   # 200
```
1. **Stateless — sem saída efêmera:** `terraform apply -var allow_ephemeral_outbound=false` → `curl` dá timeout. A entrada na 80 é permitida, mas a resposta sai por uma porta efêmera do cliente e é barrada. Num SG (stateful) isso nunca acontece.
2. **Sem entrada efêmera:** `-var allow_ephemeral_inbound=false` → o site responde, mas de dentro da instância `curl https://aws.amazon.com` / `sudo dnf update` falham (o retorno não entra).
3. **Bloqueio na NACL com SG aberto:** `-var allow_http_inbound=false` → timeout, mesmo com o `FIAP-WWW-SG` liberando 80.
4. **DENY explícito vence ALLOW:** `-var denied_cidr="SEU.IP/32"` → regra 50 avaliada antes da 100; tudo do seu IP é bloqueado.

Volte ao normal com `terraform apply` (valores padrão).

## Destruir
```bash
terraform destroy
```
As subnets voltam para a NACL padrão da VPC (allow all).

## Custo
NACLs não têm custo.
