# Lab #7 — Detecção e Resposta Inteligente

```
GuardDuty ──finding──▶ EventBridge (FIAP-EB-PORTSCAN) ──▶ Lambda FIAP-LF-PORTSCAN ──▶ EC2 isolada (FIAP-QUARANTINE-SG)
     └──────▶ Security Hub (agregação)                          └──▶ SNS (opcional)
```

- **GuardDuty** (detector) e **Security Hub** (com integração do GuardDuty).
- **EventBridge** filtrando `detail.type = Recon:EC2/Portscan` (configurável em `finding_types`).
- **Lambda `FIAP-LF-PORTSCAN`** (Python 3.12) que, conforme `response_action`, troca os SGs da instância pelo `FIAP-QUARANTINE-SG` (sem regras), para a instância, ou apenas registra.
- **IAM mínimo**: logs no próprio log group, `DescribeInstances`, e `ModifyInstanceAttribute`/`StopInstances`/`CreateTags` **somente** em instâncias com tag `Project=fiap-network`.

## Pré-requisitos
`lab-01-02` aplicado (VPC e instância `FIAP-WWW-TESTE` como alvo). Se GuardDuty/Security Hub já estiverem ligados na região, use `create_guardduty_detector=false` / `enable_securityhub=false`.

## Aplicar
```bash
cp terraform.tfvars.example terraform.tfvars
terraform init && terraform plan && terraform apply
```

## Testar
**1. Pipeline com finding de exemplo** (instância fictícia — a Lambda registra e ignora):
```bash
DET=$(aws guardduty list-detectors --query 'DetectorIds[0]' --output text)
aws guardduty create-sample-findings --detector-id $DET --finding-types Recon:EC2/Portscan
aws logs tail /aws/lambda/FIAP-LF-PORTSCAN --follow
```

**2. Teste direto da Lambda contra a instância real** (simula o evento):
```bash
IID=$(terraform -chdir=../lab-01-02-base-vpc-ec2 output -raw www_instance_id)
cat > /tmp/evt.json <<JSON
{"detail":{"type":"Recon:EC2/Portscan","severity":5,"resource":{"instanceDetails":{"instanceId":"$IID"}}}}
JSON
aws lambda invoke --function-name FIAP-LF-PORTSCAN --cli-binary-format raw-in-base64-out --payload file:///tmp/evt.json /dev/stdout
aws ec2 describe-instances --instance-ids $IID --query 'Reservations[0].Instances[0].SecurityGroups'
```
O site da instância deixa de responder (SG de quarentena). Para restaurar:
```bash
SG=$(terraform -chdir=../lab-01-02-base-vpc-ec2 output -raw www_security_group_id)
aws ec2 modify-instance-attribute --instance-id $IID --groups $SG
```

**3. Detecção real (opcional)**: de dentro da `FIAP-WWW-TESTE`, rode `sudo dnf install -y nmap && nmap -Pn -p 1-1000 <IP de outra instância sua>`. O GuardDuty pode levar de 15 min a horas para gerar `Recon:EC2/Portscan`. Escaneie **somente recursos seus**.

Findings: *GuardDuty > Findings* e *Security Hub > Findings*.

## Destruir
```bash
terraform destroy
```
Desabilitar o detector apaga os findings. Se `create_guardduty_detector=false`, o GuardDuty pré-existente continua ativo.

## Custo
GuardDuty e Security Hub têm 30 dias de trial; depois cobram por volume de eventos analisados/checks. Lambda/EventBridge: praticamente zero.
