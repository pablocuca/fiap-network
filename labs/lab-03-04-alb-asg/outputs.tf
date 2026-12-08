output "alb_dns_name" {
  value = aws_lb.public.dns_name
}

output "alb_url" {
  value = "http://${aws_lb.public.dns_name}"
}

output "alb_arn" {
  value = aws_lb.public.arn
}

output "asg_name" {
  value = aws_autoscaling_group.app.name
}

output "target_group_arns" {
  value = {
    public = aws_lb_target_group.public.arn
    app    = aws_lb_target_group.app.arn
  }
}
