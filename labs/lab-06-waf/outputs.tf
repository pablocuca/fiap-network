output "web_acl_arn" {
  value = aws_wafv2_web_acl.this.arn
}

output "protected_alb_url" {
  value = "http://${data.aws_lb.target.dns_name}"
}
