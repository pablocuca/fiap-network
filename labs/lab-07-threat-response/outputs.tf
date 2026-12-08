output "guardduty_detector_id" {
  value = try(aws_guardduty_detector.this[0].id, null)
}

output "lambda_name" {
  value = aws_lambda_function.portscan.function_name
}

output "eventbridge_rule" {
  value = aws_cloudwatch_event_rule.guardduty.name
}

output "quarantine_sg_id" {
  value = aws_security_group.quarantine.id
}
