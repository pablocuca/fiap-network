# Lab #6 — AWS WAF

Web ACL `FIAP-WEB-ACL` (escopo `REGIONAL`) associada ao ALB `FIAP-PUBLIC-LB-1`, com:

| Prioridade | Regra | Ação |
|---|---|---|
| 0 | `FIAP-BLOCK-IPSET` (IP set `FIAP-BLOCKED-IPS`) | Block |
| 1 | `FIAP-RATE-LIMIT` (por IP, `rate_limit` req / janela) | Block (HTTP 429) |
| 2 | `FIAP-BLOCK-SENSITIVE-PATHS` (`.env`, `.git`, `wp-admin`, `/admin`…) | Block |
| 3 | `FIAP-GEO-BLOCK` (opcional) | Block |
| 20–22 | AWS Managed: Common, KnownBadInputs, SQLi | Regras do grupo |

> Para proteger o CloudFront (lab 5) a Web ACL precisaria de `scope = "CLOUDFRONT"` em `us-east-1`; aqui protegemos o ALB.

## Pré-requisitos
`lab-01-02` e `lab-03-04` aplicados.

## Aplicar
```bash
cp terraform.tfvars.example terraform.tfvars
terraform init && terraform plan && terraform apply
```

## Testar
```bash
URL=$(terraform output -raw protected_alb_url)

# Normal → 200
curl -s -o /dev/null -w '%{http_code}\n' $URL/

# Caminho sensível → 403
curl -s -o /dev/null -w '%{http_code}\n' $URL/.env

# SQLi / XSS (managed rules) → 403
curl -s -o /dev/null -w '%{http_code}\n' "$URL/?id=1'%20OR%20'1'='1"
curl -s -o /dev/null -w '%{http_code}\n' "$URL/?q=<script>alert(1)</script>"

# Requisições repetidas → passam a retornar 429 (leva até ~1 min para o WAF reagir)
for i in $(seq 1 300); do curl -s -o /dev/null -w '%{http_code} ' $URL/; done; echo

# Varredura (opcional, só contra o SEU ALB)
nikto -h $URL     # ou: nmap -p 80 --script http-enum <ip-do-alb>
```
Bloqueio por IP: coloque seu IP em `blocked_ip_cidrs`, `terraform apply`, e o `curl` passa a retornar 403.

Veja resultados em *WAF & Shield > Web ACLs > FIAP-WEB-ACL > Overview / Sampled requests*.

## Destruir
```bash
terraform destroy
```

## Custo
US$ 5/mês por Web ACL + US$ 1/mês por regra (rateado por hora) + US$ 0,60 por milhão de requisições. Destrua ao terminar.
