variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "project" {
  type    = string
  default = "fiap-network"
}

variable "alb_name" {
  description = "ALB a proteger (lab-03-04)"
  type        = string
  default     = "FIAP-PUBLIC-LB-1"
}

variable "rate_limit" {
  description = "Máximo de requisições por IP na janela de avaliação antes do bloqueio"
  type        = number
  default     = 100
}

variable "rate_limit_window_sec" {
  description = "Janela de avaliação do rate limit (60, 120, 300 ou 600 s)"
  type        = number
  default     = 60
}

variable "blocked_ip_cidrs" {
  description = "Lista de CIDRs IPv4 bloqueados explicitamente (ex.: [\"203.0.113.10/32\"]) para testar a regra de IP"
  type        = list(string)
  default     = []
}

variable "blocked_countries" {
  description = "Códigos ISO de países bloqueados (vazio = regra não criada)"
  type        = list(string)
  default     = []
}

variable "enable_managed_rules" {
  description = "Ativa os grupos gerenciados AWS Common Rule Set, Known Bad Inputs e SQLi"
  type        = bool
  default     = true
}
