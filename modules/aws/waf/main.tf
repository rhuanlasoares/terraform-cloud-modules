# 1. IP Sets reutilizáveis
resource "aws_wafv2_ip_set" "this" {
  for_each = local.ip_sets

  name               = each.value.name
  description        = each.value.description
  scope              = each.value.scope
  region             = each.value.region
  ip_address_version = each.value.ip_address_version
  addresses          = each.value.addresses
  tags               = each.value.tags
}

# 2. Web ACLs WAFv2 (CloudFront ou Regional)
resource "aws_wafv2_web_acl" "this" {
  for_each = local.web_acls

  name        = each.value.name
  description = each.value.description
  scope       = each.value.scope
  region      = each.value.region
  tags        = each.value.tags

  default_action {
    dynamic "allow" {
      for_each = each.value.default_action == "allow" ? [1] : []
      content {}
    }
    dynamic "block" {
      for_each = each.value.default_action == "block" ? [1] : []
      content {}
    }
  }

  # Regras gerenciadas (ex.: AWSManagedRulesCommonRuleSet, AWSManagedRulesSQLiRuleSet)
  dynamic "rule" {
    for_each = each.value.managed_rules
    content {
      name     = rule.key
      priority = rule.value.priority

      override_action {
        dynamic "none" {
          for_each = rule.value.override_action == "none" ? [1] : []
          content {}
        }
        dynamic "count" {
          for_each = rule.value.override_action == "count" ? [1] : []
          content {}
        }
      }

      statement {
        managed_rule_group_statement {
          name        = rule.value.name
          vendor_name = rule.value.vendor_name

          dynamic "rule_action_override" {
            for_each = rule.value.rule_action_overrides
            content {
              name = rule_action_override.key
              action_to_use {
                dynamic "allow" {
                  for_each = rule_action_override.value == "allow" ? [1] : []
                  content {}
                }
                dynamic "block" {
                  for_each = rule_action_override.value == "block" ? [1] : []
                  content {}
                }
                dynamic "count" {
                  for_each = rule_action_override.value == "count" ? [1] : []
                  content {}
                }
              }
            }
          }
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = each.value.cloudwatch_metrics_enabled
        metric_name                = replace("${each.value.metric_name}-${rule.key}", "/[^0-9A-Za-z_-]/", "-")
        sampled_requests_enabled   = each.value.sampled_requests_enabled
      }
    }
  }

  # Regras de Rate Limiting
  dynamic "rule" {
    for_each = each.value.rate_limit_rules
    content {
      name     = rule.key
      priority = rule.value.priority

      action {
        dynamic "block" {
          for_each = rule.value.action == "block" ? [1] : []
          content {}
        }
        dynamic "count" {
          for_each = rule.value.action == "count" ? [1] : []
          content {}
        }
      }

      statement {
        rate_based_statement {
          limit                 = rule.value.limit
          evaluation_window_sec = rule.value.evaluation_window_sec
          aggregate_key_type    = rule.value.aggregate_key_type
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = each.value.cloudwatch_metrics_enabled
        metric_name                = replace("${each.value.metric_name}-${rule.key}", "/[^0-9A-Za-z_-]/", "-")
        sampled_requests_enabled   = each.value.sampled_requests_enabled
      }
    }
  }

  # Regras baseadas em IP Set
  dynamic "rule" {
    for_each = each.value.ip_rules
    content {
      name     = rule.key
      priority = rule.value.priority

      action {
        dynamic "allow" {
          for_each = rule.value.action == "allow" ? [1] : []
          content {}
        }
        dynamic "block" {
          for_each = rule.value.action == "block" ? [1] : []
          content {}
        }
        dynamic "count" {
          for_each = rule.value.action == "count" ? [1] : []
          content {}
        }
      }

      statement {
        ip_set_reference_statement {
          arn = rule.value.ip_set_key != null ? aws_wafv2_ip_set.this[rule.value.ip_set_key].arn : rule.value.ip_set_arn
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = each.value.cloudwatch_metrics_enabled
        metric_name                = replace("${each.value.metric_name}-${rule.key}", "/[^0-9A-Za-z_-]/", "-")
        sampled_requests_enabled   = each.value.sampled_requests_enabled
      }
    }
  }

  # Regras de Geo Match
  dynamic "rule" {
    for_each = each.value.geo_rules
    content {
      name     = rule.key
      priority = rule.value.priority

      action {
        dynamic "allow" {
          for_each = rule.value.action == "allow" ? [1] : []
          content {}
        }
        dynamic "block" {
          for_each = rule.value.action == "block" ? [1] : []
          content {}
        }
        dynamic "count" {
          for_each = rule.value.action == "count" ? [1] : []
          content {}
        }
      }

      statement {
        geo_match_statement {
          country_codes = tolist(rule.value.country_codes)
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = each.value.cloudwatch_metrics_enabled
        metric_name                = replace("${each.value.metric_name}-${rule.key}", "/[^0-9A-Za-z_-]/", "-")
        sampled_requests_enabled   = each.value.sampled_requests_enabled
      }
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = each.value.cloudwatch_metrics_enabled
    metric_name                = each.value.metric_name
    sampled_requests_enabled   = each.value.sampled_requests_enabled
  }
}
