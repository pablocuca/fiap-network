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

data "aws_subnets" "target" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.this.id]
  }
  tags = { Tier = var.target_subnet_tier }
}

locals {
  name = "FIAP-${upper(var.target_subnet_tier)}-NACL"
}

# A associação move as subnets da NACL padrão para esta.
# No destroy, as subnets voltam automaticamente para a NACL padrão.
resource "aws_network_acl" "this" {
  vpc_id     = data.aws_vpc.this.id
  subnet_ids = data.aws_subnets.target.ids
  tags       = { Name = local.name }
}

# ----------------------------- INBOUND ------------------------------------
resource "aws_network_acl_rule" "in_deny_cidr" {
  count          = var.denied_cidr == null ? 0 : 1
  network_acl_id = aws_network_acl.this.id
  egress         = false
  rule_number    = 50
  rule_action    = "deny"
  protocol       = "-1"
  cidr_block     = var.denied_cidr
}

resource "aws_network_acl_rule" "in_http" {
  count          = var.allow_http_inbound ? 1 : 0
  network_acl_id = aws_network_acl.this.id
  egress         = false
  rule_number    = 100
  rule_action    = "allow"
  protocol       = "tcp"
  from_port      = 80
  to_port        = 80
  cidr_block     = "0.0.0.0/0"
}

resource "aws_network_acl_rule" "in_ssh" {
  network_acl_id = aws_network_acl.this.id
  egress         = false
  rule_number    = 110
  rule_action    = "allow"
  protocol       = "tcp"
  from_port      = 22
  to_port        = 22
  cidr_block     = var.allowed_ssh_cidr
}

resource "aws_network_acl_rule" "in_icmp" {
  network_acl_id = aws_network_acl.this.id
  egress         = false
  rule_number    = 120
  rule_action    = "allow"
  protocol       = "icmp"
  icmp_type      = -1
  icmp_code      = -1
  cidr_block     = var.allowed_ssh_cidr
}

resource "aws_network_acl_rule" "in_vpc" {
  network_acl_id = aws_network_acl.this.id
  egress         = false
  rule_number    = 130
  rule_action    = "allow"
  protocol       = "-1"
  cidr_block     = data.aws_vpc.this.cidr_block
}

resource "aws_network_acl_rule" "in_ephemeral" {
  count          = var.allow_ephemeral_inbound ? 1 : 0
  network_acl_id = aws_network_acl.this.id
  egress         = false
  rule_number    = 200
  rule_action    = "allow"
  protocol       = "tcp"
  from_port      = var.ephemeral_from_port
  to_port        = 65535
  cidr_block     = "0.0.0.0/0"
}

# ----------------------------- OUTBOUND -----------------------------------
resource "aws_network_acl_rule" "out_http" {
  network_acl_id = aws_network_acl.this.id
  egress         = true
  rule_number    = 100
  rule_action    = "allow"
  protocol       = "tcp"
  from_port      = 80
  to_port        = 80
  cidr_block     = "0.0.0.0/0"
}

resource "aws_network_acl_rule" "out_https" {
  network_acl_id = aws_network_acl.this.id
  egress         = true
  rule_number    = 110
  rule_action    = "allow"
  protocol       = "tcp"
  from_port      = 443
  to_port        = 443
  cidr_block     = "0.0.0.0/0"
}

resource "aws_network_acl_rule" "out_icmp" {
  network_acl_id = aws_network_acl.this.id
  egress         = true
  rule_number    = 120
  rule_action    = "allow"
  protocol       = "icmp"
  icmp_type      = -1
  icmp_code      = -1
  cidr_block     = var.allowed_ssh_cidr
}

resource "aws_network_acl_rule" "out_vpc" {
  network_acl_id = aws_network_acl.this.id
  egress         = true
  rule_number    = 130
  rule_action    = "allow"
  protocol       = "-1"
  cidr_block     = data.aws_vpc.this.cidr_block
}

resource "aws_network_acl_rule" "out_ephemeral" {
  count          = var.allow_ephemeral_outbound ? 1 : 0
  network_acl_id = aws_network_acl.this.id
  egress         = true
  rule_number    = 200
  rule_action    = "allow"
  protocol       = "tcp"
  from_port      = var.ephemeral_from_port
  to_port        = 65535
  cidr_block     = "0.0.0.0/0"
}
