# Labs #1 e #2 — VPC base + EC2

Cria a rede base usada pelos demais labs:

| Recurso | Nome |
|---|---|
| VPC `10.0.0.0/16` | `FIAP-VPC` |
| Internet Gateway | `FIAP-IGW` |
| Subnets públicas `10.0.1.0/24`, `10.0.2.0/24` (AZ a/b) | `FIAP-PUBLIC-SUBNET-1/2` (tag `Tier=public`) |
| Subnets privadas `10.0.3.0/24`, `10.0.4.0/24` (AZ a/b) | `FIAP-PRIVATE-SUBNET-1/2` (tag `Tier=private`) |
| Route tables | `FIAP-PUBLIC-RT`, `FIAP-PRIVATE-RT` |
| NAT Gateway (opcional, `enable_nat_gateway = true`) | `FIAP-NAT-GATEWAY-1` |
| Security Group (80 público; 22 e ICMP do `allowed_ssh_cidr`) | `FIAP-WWW-SG` |
| EC2 Amazon Linux 2023 + httpd | `FIAP-WWW-TESTE` |

> Os outros labs localizam esta VPC pelas tags `Name=FIAP-VPC` e `Project=fiap-network`. **Mantenha este lab aplicado enquanto usa os labs 3, 4, 6, 8 e 9.**

## Pré-requisitos
- AWS CLI autenticado (`aws sts get-caller-identity`).
- Opcional: um Key Pair na região (`key_name`). Sem ele, use **EC2 Instance Connect** no console.

## Aplicar
```bash
cp terraform.tfvars.example terraform.tfvars   # ajuste allowed_ssh_cidr
terraform init
terraform plan
terraform apply
```

## Testar
```bash
curl "$(terraform output -raw www_url)"
ping -c 3 "$(terraform output -raw www_public_ip)"
ssh -i minha-chave.pem ec2-user@"$(terraform output -raw www_public_ip)"
```
Cenário privado: aplique com `-var enable_nat_gateway=true`, suba uma instância na subnet privada e verifique saída para a internet (`curl -I https://aws.amazon.com`) via NAT.

## Destruir
```bash
terraform destroy
```
Destrua os labs que dependem deste (3/4, 5, 6, 8, 9) **antes**.

## Custo
EC2 `t3.micro` (free tier elegível) + IPv4 público (~US$ 0,005/h). NAT Gateway ≈ US$ 0,045/h + dados — deixe `false` quando não precisar.
