# 1. CloudFront VPC Origins (conexão privada com ALB/NLB interno na VPC)
resource "aws_cloudfront_vpc_origin" "this" {
  for_each = local.vpc_origins

  tags = each.value.tags

  vpc_origin_endpoint_config {
    name                   = each.value.name
    arn                    = each.value.arn
    http_port              = each.value.http_port
    https_port             = each.value.https_port
    origin_protocol_policy = each.value.origin_protocol_policy

    origin_ssl_protocols {
      items    = each.value.origin_ssl_protocols
      quantity = length(each.value.origin_ssl_protocols)
    }
  }
}

# 2. Origin Access Controls (OAC)
resource "aws_cloudfront_origin_access_control" "this" {
  for_each = local.origin_access_controls

  name                              = each.value.name
  description                       = each.value.description
  origin_access_control_origin_type = each.value.origin_access_control_origin_type
  signing_behavior                  = each.value.signing_behavior
  signing_protocol                  = each.value.signing_protocol
}

# 3. Response Headers Policies (HSTS, CSP, X-Frame-Options, nosniff)
resource "aws_cloudfront_response_headers_policy" "this" {
  for_each = local.response_headers_policies

  name    = each.value.name
  comment = each.value.comment

  security_headers_config {
    strict_transport_security {
      access_control_max_age_sec = each.value.hsts_max_age_sec
      include_subdomains         = each.value.hsts_include_subdomains
      preload                    = each.value.hsts_preload
      override                   = true
    }

    dynamic "content_type_options" {
      for_each = each.value.content_type_options ? [1] : []
      content {
        override = true
      }
    }

    frame_options {
      frame_option = each.value.frame_option
      override     = true
    }

    referrer_policy {
      referrer_policy = each.value.referrer_policy
      override        = true
    }

    dynamic "xss_protection" {
      for_each = each.value.xss_protection ? [1] : []
      content {
        mode_block = true
        protection = true
        override   = true
      }
    }

    dynamic "content_security_policy" {
      for_each = each.value.content_security_policy != null ? [each.value.content_security_policy] : []
      content {
        content_security_policy = content_security_policy.value
        override                = true
      }
    }
  }
}

# 4. Distribuições CloudFront
resource "aws_cloudfront_distribution" "this" {
  for_each = local.distributions

  enabled             = each.value.enabled
  is_ipv6_enabled     = each.value.is_ipv6_enabled
  comment             = each.value.comment
  default_root_object = each.value.default_root_object
  price_class         = each.value.price_class
  http_version        = each.value.http_version
  aliases             = each.value.aliases
  web_acl_id          = each.value.web_acl_id
  tags                = each.value.tags

  dynamic "origin" {
    for_each = each.value.origins
    content {
      origin_id   = origin.key
      domain_name = origin.value.domain_name
      origin_path = origin.value.origin_path
      origin_access_control_id = (
        origin.value.origin_access_control_key != null
        ? aws_cloudfront_origin_access_control.this[origin.value.origin_access_control_key].id
        : origin.value.origin_access_control_id
      )

      dynamic "vpc_origin_config" {
        for_each = (origin.value.vpc_origin_key != null || origin.value.vpc_origin_id != null) ? [origin.value] : []
        content {
          vpc_origin_id = (
            vpc_origin_config.value.vpc_origin_key != null
            ? aws_cloudfront_vpc_origin.this[vpc_origin_config.value.vpc_origin_key].id
            : vpc_origin_config.value.vpc_origin_id
          )
          origin_read_timeout      = vpc_origin_config.value.origin_read_timeout
          origin_keepalive_timeout = vpc_origin_config.value.origin_keepalive_timeout
        }
      }

      dynamic "custom_origin_config" {
        for_each = origin.value.custom_origin_config != null ? [origin.value.custom_origin_config] : []
        content {
          http_port              = custom_origin_config.value.http_port
          https_port             = custom_origin_config.value.https_port
          origin_protocol_policy = custom_origin_config.value.origin_protocol_policy
          origin_ssl_protocols   = tolist(custom_origin_config.value.origin_ssl_protocols)
        }
      }

      dynamic "custom_header" {
        for_each = origin.value.custom_headers
        content {
          name  = custom_header.key
          value = custom_header.value
        }
      }
    }
  }

  default_cache_behavior {
    target_origin_id         = each.value.default_cache_behavior.target_origin_id
    allowed_methods          = each.value.default_cache_behavior.allowed_methods
    cached_methods           = each.value.default_cache_behavior.cached_methods
    viewer_protocol_policy   = each.value.default_cache_behavior.viewer_protocol_policy
    compress                 = each.value.default_cache_behavior.compress
    cache_policy_id          = each.value.default_cache_behavior.cache_policy_id
    origin_request_policy_id = each.value.default_cache_behavior.origin_request_policy_id
    response_headers_policy_id = (
      each.value.default_cache_behavior.response_headers_policy_key != null
      ? aws_cloudfront_response_headers_policy.this[each.value.default_cache_behavior.response_headers_policy_key].id
      : each.value.default_cache_behavior.response_headers_policy_id
    )
  }

  dynamic "ordered_cache_behavior" {
    for_each = each.value.ordered_cache_behaviors
    content {
      path_pattern             = ordered_cache_behavior.value.path_pattern
      target_origin_id         = ordered_cache_behavior.value.target_origin_id
      allowed_methods          = ordered_cache_behavior.value.allowed_methods
      cached_methods           = ordered_cache_behavior.value.cached_methods
      viewer_protocol_policy   = ordered_cache_behavior.value.viewer_protocol_policy
      compress                 = ordered_cache_behavior.value.compress
      cache_policy_id          = ordered_cache_behavior.value.cache_policy_id
      origin_request_policy_id = ordered_cache_behavior.value.origin_request_policy_id
      response_headers_policy_id = (
        ordered_cache_behavior.value.response_headers_policy_key != null
        ? aws_cloudfront_response_headers_policy.this[ordered_cache_behavior.value.response_headers_policy_key].id
        : ordered_cache_behavior.value.response_headers_policy_id
      )
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = each.value.geo_restriction_type
      locations        = each.value.geo_restriction_locations
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = each.value.acm_certificate_arn == null ? true : null
    acm_certificate_arn            = each.value.acm_certificate_arn
    ssl_support_method             = each.value.acm_certificate_arn != null ? "sni-only" : null
    minimum_protocol_version       = each.value.acm_certificate_arn != null ? each.value.minimum_protocol_version : null
  }
}
