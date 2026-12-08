# Geração de PKI para laboratório (equivalente ao easy-rsa do roteiro).
# As chaves privadas ficam no tfstate local — não use em produção.

locals {
  gen        = var.generate_certificates ? 1 : 0
  pki_domain = "fiap-network.local"
}

resource "tls_private_key" "ca" {
  count     = local.gen
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_self_signed_cert" "ca" {
  count                 = local.gen
  private_key_pem       = tls_private_key.ca[0].private_key_pem
  is_ca_certificate     = true
  validity_period_hours = 24 * 365
  allowed_uses          = ["cert_signing", "crl_signing", "digital_signature"]

  subject {
    common_name  = "FIAP Lab CA"
    organization = "fiap-network"
  }
}

resource "tls_private_key" "server" {
  count     = local.gen
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_cert_request" "server" {
  count           = local.gen
  private_key_pem = tls_private_key.server[0].private_key_pem
  dns_names       = ["server.${local.pki_domain}"]

  subject {
    common_name = "server.${local.pki_domain}"
  }
}

resource "tls_locally_signed_cert" "server" {
  count                 = local.gen
  cert_request_pem      = tls_cert_request.server[0].cert_request_pem
  ca_private_key_pem    = tls_private_key.ca[0].private_key_pem
  ca_cert_pem           = tls_self_signed_cert.ca[0].cert_pem
  validity_period_hours = 24 * 365
  allowed_uses          = ["digital_signature", "key_encipherment", "server_auth"]
}

resource "tls_private_key" "client" {
  count     = local.gen
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_cert_request" "client" {
  count           = local.gen
  private_key_pem = tls_private_key.client[0].private_key_pem
  dns_names       = ["client1.${local.pki_domain}"]

  subject {
    common_name = "client1.${local.pki_domain}"
  }
}

resource "tls_locally_signed_cert" "client" {
  count                 = local.gen
  cert_request_pem      = tls_cert_request.client[0].cert_request_pem
  ca_private_key_pem    = tls_private_key.ca[0].private_key_pem
  ca_cert_pem           = tls_self_signed_cert.ca[0].cert_pem
  validity_period_hours = 24 * 365
  allowed_uses          = ["digital_signature", "key_encipherment", "client_auth"]
}

resource "aws_acm_certificate" "server" {
  count             = local.gen
  private_key       = tls_private_key.server[0].private_key_pem
  certificate_body  = tls_locally_signed_cert.server[0].cert_pem
  certificate_chain = tls_self_signed_cert.ca[0].cert_pem
  tags              = { Name = "FIAP-VPN-SERVER-CERT" }
}

resource "aws_acm_certificate" "client" {
  count             = local.gen
  private_key       = tls_private_key.client[0].private_key_pem
  certificate_body  = tls_locally_signed_cert.client[0].cert_pem
  certificate_chain = tls_self_signed_cert.ca[0].cert_pem
  tags              = { Name = "FIAP-VPN-CLIENT-CERT" }
}
