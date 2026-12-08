variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "project" {
  type    = string
  default = "fiap-network"
}

variable "monthly_limit_usd" {
  description = "Limite mensal do orçamento em USD"
  type        = number
  default     = 10
}

variable "alert_emails" {
  description = "E-mails que recebem os alertas do AWS Budgets"
  type        = list(string)
}
