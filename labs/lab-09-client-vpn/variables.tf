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

variable "client_cidr_block" {
  description = "CIDR atribuído aos clientes VPN (não pode sobrepor a VPC; /12 a /22)"
  type        = string
  default     = "172.16.0.0/22"
}

variable "target_subnet_tier" {
  description = "Subnets associadas ao endpoint (\"private\" ou \"public\")"
  type        = string
  default     = "private"
}

variable "associate_all_subnets" {
  description = "false = associa só 1 subnet (custo de 1 associação/h); true = uma por AZ (HA, custo dobrado)"
  type        = bool
  default     = false
}

variable "split_tunnel" {
  description = "true = só o tráfego para a VPC passa pela VPN"
  type        = bool
  default     = true
}

variable "generate_certificates" {
  description = <<-EOT
    true  = gera CA/servidor/cliente com o provider tls, importa no ACM e grava o .ovpn pronto (chaves ficam no tfstate — apenas para laboratório).
    false = usa certificados já importados no ACM (server_certificate_arn e client_root_certificate_arn).
  EOT
  type        = bool
  default     = true
}

variable "server_certificate_arn" {
  description = "ARN do certificado do servidor no ACM (quando generate_certificates = false)"
  type        = string
  default     = null
}

variable "client_root_certificate_arn" {
  description = "ARN do certificado do cliente/CA no ACM (quando generate_certificates = false)"
  type        = string
  default     = null
}

variable "ovpn_output_path" {
  description = "Onde gravar o .ovpn gerado (ignorado pelo .gitignore)"
  type        = string
  default     = "fiap-client-vpn.ovpn"
}

variable "create_test_instance" {
  description = "Cria uma EC2 sem IP público na subnet privada para testar o acesso via VPN"
  type        = bool
  default     = true
}
