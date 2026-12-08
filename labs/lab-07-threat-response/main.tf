data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

data "aws_vpc" "this" {
  filter {
    name   = "tag:Name"
    values = [var.vpc_name]
  }
  filter {
    name   = "tag:Project"
    values = [var.project]
  }
}

# ---------------------------------------------------------------------------
# GuardDuty + Security Hub
# ---------------------------------------------------------------------------
resource "aws_guardduty_detector" "this" {
  count                        = var.create_guardduty_detector ? 1 : 0
  enable                       = true
  finding_publishing_frequency = "FIFTEEN_MINUTES"
  tags                         = { Name = "FIAP-GUARDDUTY" }
}

resource "aws_securityhub_account" "this" {
  count                    = var.enable_securityhub ? 1 : 0
  enable_default_standards = false
}

resource "aws_securityhub_product_subscription" "guardduty" {
  count       = var.enable_securityhub ? 1 : 0
  product_arn = "arn:aws:securityhub:${data.aws_region.current.name}::product/aws/guardduty"
  depends_on  = [aws_securityhub_account.this]
}

# ---------------------------------------------------------------------------
# SG de quarentena (sem regras de entrada/saída)
# ---------------------------------------------------------------------------
resource "aws_security_group" "quarantine" {
  name        = "FIAP-QUARANTINE-SG"
  description = "Isolamento de instancias comprometidas (sem regras)"
  vpc_id      = data.aws_vpc.this.id

  # egress = [] faz o Terraform remover a regra "allow all" padrão da AWS
  egress = []

  tags = { Name = "FIAP-QUARANTINE-SG" }
}

# ---------------------------------------------------------------------------
# Lambda FIAP-LF-PORTSCAN
# ---------------------------------------------------------------------------
data "archive_file" "lambda" {
  type        = "zip"
  source_file = "${path.module}/lambda/portscan_handler.py"
  output_path = "${path.module}/.build/portscan_handler.zip"
}

resource "aws_cloudwatch_log_group" "lambda" {
  name              = "/aws/lambda/FIAP-LF-PORTSCAN"
  retention_in_days = 7
  tags              = { Name = "FIAP-LF-PORTSCAN-LOGS" }
}

data "aws_iam_policy_document" "assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda" {
  name               = "FIAP-LF-PORTSCAN-ROLE"
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags               = { Name = "FIAP-LF-PORTSCAN-ROLE" }
}

data "aws_iam_policy_document" "lambda" {
  statement {
    sid       = "Logs"
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.lambda.arn}:*"]
  }

  statement {
    sid       = "Describe"
    actions   = ["ec2:DescribeInstances"]
    resources = ["*"]
  }

  # Só atua em instâncias do projeto (tag Project=fiap-network)
  statement {
    sid = "RespondOnProjectInstances"
    actions = [
      "ec2:ModifyInstanceAttribute",
      "ec2:StopInstances",
      "ec2:CreateTags",
    ]
    resources = ["arn:aws:ec2:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:instance/*"]
    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = [var.project]
    }
  }

  # ModifyInstanceAttribute também é autorizado contra o SG de destino
  statement {
    sid       = "UseQuarantineSG"
    actions   = ["ec2:ModifyInstanceAttribute"]
    resources = [aws_security_group.quarantine.arn]
  }

  dynamic "statement" {
    for_each = var.alert_email == null ? [] : [1]
    content {
      sid       = "Notify"
      actions   = ["sns:Publish"]
      resources = [aws_sns_topic.alerts[0].arn]
    }
  }
}

resource "aws_iam_role_policy" "lambda" {
  name   = "FIAP-LF-PORTSCAN-POLICY"
  role   = aws_iam_role.lambda.id
  policy = data.aws_iam_policy_document.lambda.json
}

resource "aws_lambda_function" "portscan" {
  function_name    = "FIAP-LF-PORTSCAN"
  description      = "Resposta automatica a findings Recon:EC2/Portscan do GuardDuty"
  role             = aws_iam_role.lambda.arn
  runtime          = "python3.12"
  handler          = "portscan_handler.lambda_handler"
  filename         = data.archive_file.lambda.output_path
  source_code_hash = data.archive_file.lambda.output_base64sha256
  timeout          = 30

  environment {
    variables = {
      RESPONSE_ACTION    = var.response_action
      QUARANTINE_SG_ID   = aws_security_group.quarantine.id
      REQUIRED_TAG_KEY   = "Project"
      REQUIRED_TAG_VALUE = var.project
      SNS_TOPIC_ARN      = var.alert_email == null ? "" : aws_sns_topic.alerts[0].arn
    }
  }

  depends_on = [aws_cloudwatch_log_group.lambda, aws_iam_role_policy.lambda]
  tags       = { Name = "FIAP-LF-PORTSCAN" }
}

# ---------------------------------------------------------------------------
# EventBridge
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_event_rule" "guardduty" {
  name        = "FIAP-EB-PORTSCAN"
  description = "Findings do GuardDuty de reconhecimento/portscan"

  event_pattern = jsonencode({
    source        = ["aws.guardduty"]
    "detail-type" = ["GuardDuty Finding"]
    detail = {
      type = var.finding_types
    }
  })

  tags = { Name = "FIAP-EB-PORTSCAN" }
}

resource "aws_cloudwatch_event_target" "lambda" {
  rule      = aws_cloudwatch_event_rule.guardduty.name
  target_id = "FIAP-LF-PORTSCAN"
  arn       = aws_lambda_function.portscan.arn
}

resource "aws_lambda_permission" "eventbridge" {
  statement_id  = "AllowEventBridgeInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.portscan.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.guardduty.arn
}

# ---------------------------------------------------------------------------
# SNS (opcional)
# ---------------------------------------------------------------------------
resource "aws_sns_topic" "alerts" {
  count = var.alert_email == null ? 0 : 1
  name  = "FIAP-SECURITY-ALERTS"
  tags  = { Name = "FIAP-SECURITY-ALERTS" }
}

resource "aws_sns_topic_subscription" "email" {
  count     = var.alert_email == null ? 0 : 1
  topic_arn = aws_sns_topic.alerts[0].arn
  protocol  = "email"
  endpoint  = var.alert_email
}
