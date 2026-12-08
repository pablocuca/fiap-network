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
  server_cert_arn = var.generate_certificates ? aws_acm_certificate.server[0].arn : var.server_certificate_arn
  client_cert_arn = var.generate_certificates ? aws_acm_certificate.client[0].arn : var.client_root_certificate_arn
  subnet_ids      = var.associate_all_subnets ? data.aws_subnets.target.ids : slice(sort(data.aws_subnets.target.ids), 0, 1)
}

# ---------------------------------------------------------------------------
# Security Group aplicado às ENIs do endpoint
# ---------------------------------------------------------------------------
resource "aws_security_group" "vpn" {
  name        = "FIAP-CLIENT-VPN-SG"
  description = "SG do Client VPN Endpoint"
  vpc_id      = data.aws_vpc.this.id
  tags        = { Name = "FIAP-CLIENT-VPN-SG" }
}

resource "aws_vpc_security_group_egress_rule" "vpn_to_vpc" {
  security_group_id = aws_security_group.vpn.id
  ip_protocol       = "-1"
  cidr_ipv4         = data.aws_vpc.this.cidr_block
}

# ---------------------------------------------------------------------------
# Client VPN Endpoint
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "vpn" {
  name              = "/fiap/client-vpn"
  retention_in_days = 7
  tags              = { Name = "FIAP-CLIENT-VPN-LOGS" }
}

resource "aws_cloudwatch_log_stream" "vpn" {
  name           = "connections"
  log_group_name = aws_cloudwatch_log_group.vpn.name
}

resource "aws_ec2_client_vpn_endpoint" "this" {
  description            = "FIAP-CLIENT-VPN"
  server_certificate_arn = local.server_cert_arn
  client_cidr_block      = var.client_cidr_block
  split_tunnel           = var.split_tunnel
  vpc_id                 = data.aws_vpc.this.id
  security_group_ids     = [aws_security_group.vpn.id]
  transport_protocol     = "udp"
  vpn_port               = 443
  dns_servers            = [cidrhost(data.aws_vpc.this.cidr_block, 2)]

  authentication_options {
    type                       = "certificate-authentication"
    root_certificate_chain_arn = local.client_cert_arn
  }

  connection_log_options {
    enabled               = true
    cloudwatch_log_group  = aws_cloudwatch_log_group.vpn.name
    cloudwatch_log_stream = aws_cloudwatch_log_stream.vpn.name
  }

  tags = { Name = "FIAP-CLIENT-VPN" }

  lifecycle {
    precondition {
      condition     = local.server_cert_arn != null && local.client_cert_arn != null
      error_message = "Com generate_certificates = false, informe server_certificate_arn e client_root_certificate_arn."
    }
  }
}

resource "aws_ec2_client_vpn_network_association" "this" {
  for_each               = toset(local.subnet_ids)
  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.this.id
  subnet_id              = each.value
}

resource "aws_ec2_client_vpn_authorization_rule" "vpc" {
  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.this.id
  target_network_cidr    = data.aws_vpc.this.cidr_block
  authorize_all_groups   = true
  description            = "Acesso a toda a VPC"
}

# ---------------------------------------------------------------------------
# Instância privada de teste (sem IP público)
# ---------------------------------------------------------------------------
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_security_group" "private_test" {
  count       = var.create_test_instance ? 1 : 0
  name        = "FIAP-VPN-TEST-SG"
  description = "Permite ICMP/SSH/HTTP vindos do Client VPN"
  vpc_id      = data.aws_vpc.this.id
  tags        = { Name = "FIAP-VPN-TEST-SG" }
}

resource "aws_vpc_security_group_ingress_rule" "private_test_from_vpn" {
  count                        = var.create_test_instance ? 1 : 0
  security_group_id            = aws_security_group.private_test[0].id
  ip_protocol                  = "-1"
  referenced_security_group_id = aws_security_group.vpn.id
}

resource "aws_vpc_security_group_egress_rule" "private_test_all" {
  count             = var.create_test_instance ? 1 : 0
  security_group_id = aws_security_group.private_test[0].id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_instance" "private_test" {
  count                       = var.create_test_instance ? 1 : 0
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = "t3.micro"
  subnet_id                   = local.subnet_ids[0]
  vpc_security_group_ids      = [aws_security_group.private_test[0].id]
  associate_public_ip_address = false

  metadata_options {
    http_tokens = "required"
  }

  tags = { Name = "FIAP-VPN-PRIVATE-TESTE" }

  lifecycle {
    ignore_changes = [ami]
  }
}

# ---------------------------------------------------------------------------
# Arquivo .ovpn (somente quando os certificados são gerados aqui)
# ---------------------------------------------------------------------------
resource "local_sensitive_file" "ovpn" {
  count           = var.generate_certificates ? 1 : 0
  filename        = "${path.module}/${var.ovpn_output_path}"
  file_permission = "0600"
  content = templatefile("${path.module}/client.ovpn.tftpl", {
    endpoint_dns = trimprefix(aws_ec2_client_vpn_endpoint.this.dns_name, "*.")
    ca_cert      = trimspace(tls_self_signed_cert.ca[0].cert_pem)
    client_cert  = trimspace(tls_locally_signed_cert.client[0].cert_pem)
    client_key   = trimspace(tls_private_key.client[0].private_key_pem)
  })
}
