output "vpc_id" {
  value = aws_vpc.this.id
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  value = aws_subnet.private[*].id
}

output "www_security_group_id" {
  value = aws_security_group.www.id
}

output "nat_gateway_id" {
  value = try(aws_nat_gateway.this[0].id, null)
}

output "www_instance_id" {
  value = try(aws_instance.www[0].id, null)
}

output "www_public_ip" {
  value = try(aws_instance.www[0].public_ip, null)
}

output "www_url" {
  value = try("http://${aws_instance.www[0].public_ip}", null)
}
