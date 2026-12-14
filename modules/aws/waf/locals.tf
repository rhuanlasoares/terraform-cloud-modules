locals {
  ip_sets = {
    for k, s in var.ip_sets : k => {
      name               = coalesce(s.name, k)
      description        = s.description
      scope              = s.scope
      region             = s.scope == "CLOUDFRONT" ? coalesce(s.region, "us-east-1") : s.region
      ip_address_version = s.ip_address_version
      addresses          = tolist(s.addresses)
      tags = merge(var.default_tags, s.tags, {
        Name = coalesce(s.name, k)
      })
    }
  }

  web_acls = {
    for k, w in var.web_acls : k => {
      name                       = coalesce(w.name, k)
      description                = w.description
      scope                      = w.scope
      region                     = w.scope == "CLOUDFRONT" ? coalesce(w.region, "us-east-1") : w.region
      default_action             = w.default_action
      cloudwatch_metrics_enabled = w.cloudwatch_metrics_enabled
      sampled_requests_enabled   = w.sampled_requests_enabled
      metric_name                = replace(coalesce(w.name, k), "/[^0-9A-Za-z_-]/", "-")
      managed_rules              = w.managed_rules
      rate_limit_rules           = w.rate_limit_rules
      ip_rules                   = w.ip_rules
      geo_rules                  = w.geo_rules
      tags = merge(var.default_tags, w.tags, {
        Name = coalesce(w.name, k)
      })
    }
  }
}
