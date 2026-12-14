locals {
  vpc_origins = {
    for k, v in var.vpc_origins : k => {
      name                   = coalesce(v.name, k)
      arn                    = v.arn
      http_port              = v.http_port
      https_port             = v.https_port
      origin_protocol_policy = v.origin_protocol_policy
      origin_ssl_protocols   = tolist(v.origin_ssl_protocols)
      tags = merge(var.default_tags, v.tags, {
        Name = coalesce(v.name, k)
      })
    }
  }

  origin_access_controls = {
    for k, o in var.origin_access_controls : k => {
      name                              = coalesce(o.name, k)
      description                       = o.description
      origin_access_control_origin_type = o.origin_access_control_origin_type
      signing_behavior                  = o.signing_behavior
      signing_protocol                  = o.signing_protocol
    }
  }

  response_headers_policies = {
    for k, p in var.response_headers_policies : k => {
      name                    = coalesce(p.name, k)
      comment                 = p.comment
      hsts_max_age_sec        = p.hsts_max_age_sec
      hsts_include_subdomains = p.hsts_include_subdomains
      hsts_preload            = p.hsts_preload
      content_type_options    = p.content_type_options
      frame_option            = p.frame_option
      referrer_policy         = p.referrer_policy
      xss_protection          = p.xss_protection
      content_security_policy = p.content_security_policy
    }
  }

  distributions = {
    for k, d in var.distributions : k => {
      enabled                   = d.enabled
      is_ipv6_enabled           = d.is_ipv6_enabled
      comment                   = d.comment
      default_root_object       = d.default_root_object
      price_class               = d.price_class
      http_version              = d.http_version
      aliases                   = length(d.aliases) > 0 ? tolist(d.aliases) : null
      web_acl_id                = d.web_acl_id
      acm_certificate_arn       = d.acm_certificate_arn
      minimum_protocol_version  = d.minimum_protocol_version
      geo_restriction_type      = d.geo_restriction_type
      geo_restriction_locations = length(d.geo_restriction_locations) > 0 ? tolist(d.geo_restriction_locations) : null
      origins                   = d.origins
      default_cache_behavior    = d.default_cache_behavior
      ordered_cache_behaviors   = d.ordered_cache_behaviors
      tags = merge(var.default_tags, d.tags, {
        Name = k
      })
    }
  }
}
