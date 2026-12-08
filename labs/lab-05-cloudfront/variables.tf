variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "project" {
  type    = string
  default = "fiap-network"
}

variable "alb_name" {
  description = "Nome do ALB de origem (criado no lab-03-04)"
  type        = string
  default     = "FIAP-PUBLIC-LB-1"
}

variable "price_class" {
  description = "PriceClass_100 = só América do Norte/Europa (mais barato)"
  type        = string
  default     = "PriceClass_100"
}

variable "enable_caching" {
  description = "true = política Managed-CachingOptimized; false = Managed-CachingDisabled (vê o balanceamento a cada request)"
  type        = bool
  default     = false
}

variable "web_acl_arn" {
  description = "ARN de uma Web ACL WAF com escopo CLOUDFRONT (opcional, criada em us-east-1)"
  type        = string
  default     = null
}
