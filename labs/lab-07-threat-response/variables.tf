variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "project" {
  type    = string
  default = "fiap-network"
}

variable "vpc_name" {
  description = "VPC onde o SG de quarentena será criado (lab-01-02)"
  type        = string
  default     = "FIAP-VPC"
}

variable "create_guardduty_detector" {
  description = "Cria o detector do GuardDuty. Use false se o GuardDuty já estiver habilitado na conta/região."
  type        = bool
  default     = true
}

variable "enable_securityhub" {
  description = "Habilita o Security Hub. Use false se já estiver habilitado na conta/região."
  type        = bool
  default     = true
}

variable "finding_types" {
  description = "Tipos de finding do GuardDuty que disparam a Lambda"
  type        = list(string)
  default     = ["Recon:EC2/Portscan"]
}

variable "response_action" {
  description = "Ação da Lambda sobre a instância: \"isolate\" (troca SGs pelo SG de quarentena), \"stop\" ou \"none\" (só registra)"
  type        = string
  default     = "isolate"

  validation {
    condition     = contains(["isolate", "stop", "none"], var.response_action)
    error_message = "Use isolate, stop ou none."
  }
}

variable "alert_email" {
  description = "E-mail para receber alertas via SNS (opcional; exige confirmar a inscrição)"
  type        = string
  default     = null
}
