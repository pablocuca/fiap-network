output "network_acl_id" {
  value = aws_network_acl.this.id
}

output "associated_subnet_ids" {
  value = data.aws_subnets.target.ids
}
