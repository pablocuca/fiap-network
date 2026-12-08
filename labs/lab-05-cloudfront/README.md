# Lab #5 — CloudFront

Distribuição `FIAP-CF-DISTRIBUTION` com origem no ALB `FIAP-PUBLIC-LB-1` (HTTP até a origem, HTTPS para o usuário com certificado padrão `*.cloudfront.net`).

> No PDF este lab não é suportado no AWS Academy; aqui roda na conta própria.

## Pré-requisitos
`lab-01-02` e `lab-03-04` aplicados.

## Aplicar
```bash
terraform init && terraform plan && terraform apply
```
A criação/propagação leva de 5 a 15 minutos.

## Testar
```bash
CF=$(terraform output -raw cloudfront_url)
curl -sI $CF | grep -i -E 'x-cache|x-amz-cf-pop|via'
for i in $(seq 1 5); do curl -s $CF | grep -o 'i-[0-9a-f]*'; done
```
- `enable_caching = false` → cada request chega no ALB (IDs alternam, `X-Cache: Miss`).
- `enable_caching = true` → `X-Cache: Hit from cloudfront` após o primeiro acesso.
- Compare latência: `curl -o /dev/null -s -w '%{time_total}\n' $CF` vs. o DNS do ALB.

## Destruir
```bash
terraform destroy
```
O destroy desabilita e remove a distribuição (pode levar ~15 min).

## Custo
Sem custo fixo por hora; cobra por requisição/transferência (free tier generoso).
