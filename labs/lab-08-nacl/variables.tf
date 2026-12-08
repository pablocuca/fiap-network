variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "project" {
  type    = string
  default = "fiap-network"
}

variable "vpc_name" {
  type    = string
  default = "FIAP-VPC"
}

variable "target_subnet_tier" {
  description = "Subnets que recebem a NACL: \"public\" ou \"private\""
  type        = string
  default     = "public"
}

variable "allowed_ssh_cidr" {
  description = "CIDR autorizado a SSH/ICMP pela NACL"
  type        = string

  validation {
    condition     = can(cidrhost(var.allowed_ssh_cidr, 0))
    error_message = "Informe um CIDR válido, ex.: 203.0.113.10/32."
  }
}

variable "allow_http_inbound" {
  description = "Regra de entrada 80/TCP. Coloque false para ver a NACL bloquear mesmo com o SG liberado."
  type        = bool
  default     = true
}

variable "allow_ephemeral_inbound" {
  description = "Entrada de portas efêmeras 1024-65535 (retorno de conexões iniciadas pela instância: dnf, curl)."
  type        = bool
  default     = true
}

variable "allow_ephemeral_outbound" {
  description = "Saída de portas efêmeras 1024-65535 (resposta HTTP/SSH ao cliente). false = demonstra o comportamento stateless."
  type        = bool
  default     = true
}

variable "denied_cidr" {
  description = "CIDR negado explicitamente com regra DENY de prioridade alta (opcional)"
  type        = string
  default     = null
}

variable "ephemeral_from_port" {
  type    = number
  default = 1024
}
