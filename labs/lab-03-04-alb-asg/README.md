# Labs #3 e #4 — Application Load Balancer + Auto Scaling

| Recurso | Nome |
|---|---|
| Target Group padrão (`/`) | `FIAP-PUBLIC-TG` |
| Target Group por caminho (`/app/*`) | `FIAP-APP-TG` |
| ALB multi-AZ (subnets públicas) | `FIAP-PUBLIC-LB-1` |
| Launch Template (AL2023 + httpd + stress-ng) | `FIAP-LT-*` |
| Auto Scaling Group (2–4, Target Tracking CPU 50%) | `FIAP-ASG-1` |
| SGs | `FIAP-ALB-SG` (80 público), `FIAP-APP-SG` (80 só do ALB) |

## Pré-requisitos
`lab-01-02-base-vpc-ec2` aplicado. Para `instance_subnet_tier = "private"`, o NAT do lab-01-02 precisa estar habilitado.

## Aplicar
```bash
cp terraform.tfvars.example terraform.tfvars
terraform init && terraform plan && terraform apply
```
Aguarde ~2 min até os targets ficarem `healthy`.

## Testar
**Balanceamento** — o ID/AZ da instância deve alternar:
```bash
URL=$(terraform output -raw alb_url)
for i in $(seq 1 10); do curl -s $URL | grep -o 'i-[0-9a-f]*'; done
curl -s $URL/app/
```
**Escala sob carga** — conecte numa instância (SSH ou EC2 Instance Connect) e rode:
```bash
stress --cpu 2 --timeout 600
```
Acompanhe em *EC2 > Auto Scaling Groups > FIAP-ASG-1 > Activity* ou:
```bash
aws autoscaling describe-scaling-activities --auto-scaling-group-name FIAP-ASG-1 --max-items 5
```
Após o fim do stress, o ASG volta à capacidade mínima (scale-in leva ~15 min).

## Destruir
Destrua antes os labs 5 e 6 se estiverem usando este ALB.
```bash
terraform destroy
```

## Custo
ALB ≈ US$ 0,0225/h + LCU; 2 × `t3.micro`. Destrua ao final da sessão.
