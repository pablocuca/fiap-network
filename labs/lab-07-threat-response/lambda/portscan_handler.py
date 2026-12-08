"""FIAP-LF-PORTSCAN: responde a findings do GuardDuty (ex.: Recon:EC2/Portscan).

Ações (env RESPONSE_ACTION):
  isolate -> substitui os SGs da instância pelo SG de quarentena
  stop    -> para a instância
  none    -> apenas registra o evento
Só atua em instâncias com a tag REQUIRED_TAG_KEY=REQUIRED_TAG_VALUE.
"""
import json
import logging
import os

import boto3
from botocore.exceptions import ClientError

log = logging.getLogger()
log.setLevel(logging.INFO)

ec2 = boto3.client("ec2")
sns = boto3.client("sns")

ACTION = os.environ.get("RESPONSE_ACTION", "isolate")
QUARANTINE_SG = os.environ["QUARANTINE_SG_ID"]
TAG_KEY = os.environ.get("REQUIRED_TAG_KEY", "Project")
TAG_VALUE = os.environ.get("REQUIRED_TAG_VALUE", "fiap-network")
TOPIC = os.environ.get("SNS_TOPIC_ARN", "")


def notify(subject, body):
    log.info("%s | %s", subject, body)
    if TOPIC:
        sns.publish(TopicArn=TOPIC, Subject=subject[:100], Message=body)


def lambda_handler(event, context):
    detail = event.get("detail", {})
    finding_type = detail.get("type", "desconhecido")
    severity = detail.get("severity")
    is_sample = detail.get("service", {}).get("additionalInfo", {}).get("sample", False)
    instance_id = (
        detail.get("resource", {}).get("instanceDetails", {}).get("instanceId")
    )

    log.info("Finding %s (sev %s, sample=%s) instance=%s", finding_type, severity, is_sample, instance_id)

    if not instance_id:
        notify("FIAP: finding sem instância", json.dumps(detail)[:3000])
        return {"status": "ignored", "reason": "no instance"}

    try:
        res = ec2.describe_instances(InstanceIds=[instance_id])
    except ClientError as err:
        # Findings de exemplo (create-sample-findings) usam IDs fictícios
        notify(f"FIAP: {finding_type} em {instance_id} (não encontrada)", str(err))
        return {"status": "ignored", "reason": "instance not found", "sample": is_sample}

    inst = res["Reservations"][0]["Instances"][0]
    tags = {t["Key"]: t["Value"] for t in inst.get("Tags", [])}
    if tags.get(TAG_KEY) != TAG_VALUE:
        notify(f"FIAP: {finding_type} em {instance_id}", "Instância fora do projeto; nenhuma ação.")
        return {"status": "skipped", "reason": "tag mismatch"}

    previous_sgs = [g["GroupId"] for g in inst.get("SecurityGroups", [])]

    if ACTION == "isolate":
        ec2.modify_instance_attribute(InstanceId=instance_id, Groups=[QUARANTINE_SG])
    elif ACTION == "stop":
        ec2.stop_instances(InstanceIds=[instance_id])

    if ACTION != "none":
        ec2.create_tags(
            Resources=[instance_id],
            Tags=[
                {"Key": "SecurityStatus", "Value": f"{ACTION}d-by-FIAP-LF-PORTSCAN"},
                {"Key": "PreviousSecurityGroups", "Value": ",".join(previous_sgs)[:255]},
            ],
        )

    notify(
        f"FIAP: {finding_type} -> {ACTION} {instance_id}",
        f"Instância {instance_id} ({tags.get('Name', '')}) ação={ACTION}. SGs anteriores: {previous_sgs}",
    )
    return {"status": "done", "action": ACTION, "instance": instance_id, "previous_sgs": previous_sgs}
