variable "aws_region" {
  description = "Região AWS"
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Valor da tag Project (usada pelos outros labs para localizar a VPC)"
  type        = string
  default     = "fiap-network"
}

variable "vpc_cidr" {
  description = "CIDR da VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDRs das subnets públicas (uma por AZ)"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDRs das subnets privadas (uma por AZ)"
  type        = list(string)
  default     = ["10.0.3.0/24", "10.0.4.0/24"]
}

variable "enable_nat_gateway" {
  description = "Cria o FIAP-NAT-GATEWAY-1 para as subnets privadas. ATENÇÃO: cobra por hora (~US$ 0,045/h + dados)."
  type        = bool
  default     = false
}

variable "allowed_ssh_cidr" {
  description = "CIDR autorizado a acessar SSH/ICMP (ex.: \"203.0.113.10/32\" — seu IP público)"
  type        = string

  validation {
    condition     = can(cidrhost(var.allowed_ssh_cidr, 0))
    error_message = "allowed_ssh_cidr precisa ser um CIDR válido, ex.: 203.0.113.10/32."
  }
}

variable "instance_type" {
  description = "Tipo da instância EC2 de teste"
  type        = string
  default     = "t3.micro"
}

variable "key_name" {
  description = "Nome de um Key Pair já existente na região para SSH (null = sem chave; use EC2 Instance Connect)"
  type        = string
  default     = null
}

variable "create_test_instance" {
  description = "Cria a instância FIAP-WWW-TESTE"
  type        = bool
  default     = true
}
