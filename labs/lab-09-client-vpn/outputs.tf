output "client_vpn_endpoint_id" {
  value = aws_ec2_client_vpn_endpoint.this.id
}

output "client_vpn_dns_name" {
  value = aws_ec2_client_vpn_endpoint.this.dns_name
}

output "associated_subnet_ids" {
  value = local.subnet_ids
}

output "ovpn_file" {
  value = try(local_sensitive_file.ovpn[0].filename, "Gere com: aws ec2 export-client-vpn-client-configuration")
}

output "private_test_instance_ip" {
  value = try(aws_instance.private_test[0].private_ip, null)
}
