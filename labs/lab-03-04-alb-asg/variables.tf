variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "project" {
  type    = string
  default = "fiap-network"
}

variable "vpc_name" {
  description = "Tag Name da VPC criada no lab-01-02"
  type        = string
  default     = "FIAP-VPC"
}

variable "allowed_ssh_cidr" {
  description = "CIDR autorizado a SSH nas instâncias do ASG"
  type        = string

  validation {
    condition     = can(cidrhost(var.allowed_ssh_cidr, 0))
    error_message = "Informe um CIDR válido, ex.: 203.0.113.10/32."
  }
}

variable "instance_subnet_tier" {
  description = "Onde as instâncias do ASG sobem: \"public\" (sem NAT) ou \"private\" (exige NAT do lab-01-02)"
  type        = string
  default     = "public"

  validation {
    condition     = contains(["public", "private"], var.instance_subnet_tier)
    error_message = "Use \"public\" ou \"private\"."
  }
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "key_name" {
  type    = string
  default = null
}

variable "asg_min_size" {
  type    = number
  default = 2
}

variable "asg_desired_capacity" {
  type    = number
  default = 2
}

variable "asg_max_size" {
  type    = number
  default = 4
}

variable "cpu_target" {
  description = "Meta de CPU média (%) da política Target Tracking"
  type        = number
  default     = 50
}
