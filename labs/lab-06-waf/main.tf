data "aws_lb" "target" {
  name = var.alb_name
}

resource "aws_wafv2_ip_set" "blocked" {
  name               = "FIAP-BLOCKED-IPS"
  scope              = "REGIONAL"
  ip_address_version = "IPV4"
  addresses          = var.blocked_ip_cidrs
  tags               = { Name = "FIAP-BLOCKED-IPS" }
}

locals {
  managed_groups = var.enable_managed_rules ? {
    AWSManagedRulesCommonRuleSet         = 20
    AWSManagedRulesKnownBadInputsRuleSet = 21
    AWSManagedRulesSQLiRuleSet           = 22
  } : {}
}

resource "aws_wafv2_web_acl" "this" {
  name        = "FIAP-WEB-ACL"
  description = "Web ACL do lab de WAF (FIAP)"
  scope       = "REGIONAL"

  default_action {
    allow {}
  }

  # 1) Bloqueio explícito por IP
  rule {
    name     = "FIAP-BLOCK-IPSET"
    priority = 0

    action {
      block {}
    }

    statement {
      ip_set_reference_statement {
        arn = aws_wafv2_ip_set.blocked.arn
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "FIAP-BLOCK-IPSET"
      sampled_requests_enabled   = true
    }
  }

  # 2) Rate limit (requisições repetidas)
  rule {
    name     = "FIAP-RATE-LIMIT"
    priority = 1

    action {
      block {
        custom_response {
          response_code = 429
        }
      }
    }

    statement {
      rate_based_statement {
        limit                 = var.rate_limit
        evaluation_window_sec = var.rate_limit_window_sec
        aggregate_key_type    = "IP"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "FIAP-RATE-LIMIT"
      sampled_requests_enabled   = true
    }
  }

  # 3) Bloqueio de caminhos sensíveis (exposição/varredura)
  rule {
    name     = "FIAP-BLOCK-SENSITIVE-PATHS"
    priority = 2

    action {
      block {}
    }

    statement {
      regex_match_statement {
        regex_string = "(?i)(\\.env|\\.git|wp-admin|wp-login|phpmyadmin|/admin)"
        field_to_match {
          uri_path {}
        }
        text_transformation {
          priority = 0
          type     = "URL_DECODE"
        }
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "FIAP-BLOCK-SENSITIVE-PATHS"
      sampled_requests_enabled   = true
    }
  }

  # 4) Geo block (opcional)
  dynamic "rule" {
    for_each = length(var.blocked_countries) > 0 ? [1] : []
    content {
      name     = "FIAP-GEO-BLOCK"
      priority = 3

      action {
        block {}
      }

      statement {
        geo_match_statement {
          country_codes = var.blocked_countries
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = true
        metric_name                = "FIAP-GEO-BLOCK"
        sampled_requests_enabled   = true
      }
    }
  }

  # 5) Grupos gerenciados da AWS
  dynamic "rule" {
    for_each = local.managed_groups
    content {
      name     = rule.key
      priority = rule.value

      override_action {
        none {}
      }

      statement {
        managed_rule_group_statement {
          vendor_name = "AWS"
          name        = rule.key
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = true
        metric_name                = rule.key
        sampled_requests_enabled   = true
      }
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "FIAP-WEB-ACL"
    sampled_requests_enabled   = true
  }

  tags = { Name = "FIAP-WEB-ACL" }
}

resource "aws_wafv2_web_acl_association" "alb" {
  resource_arn = data.aws_lb.target.arn
  web_acl_arn  = aws_wafv2_web_acl.this.arn
}
