# 1. Application Load Balancers
resource "aws_lb" "this" {
  for_each = local.albs

  name                       = each.value.name
  region                     = each.value.region
  internal                   = each.value.internal
  load_balancer_type         = "application"
  subnets                    = each.value.subnet_ids
  security_groups            = each.value.security_group_ids
  idle_timeout               = each.value.idle_timeout
  enable_deletion_protection = each.value.enable_deletion_protection
  drop_invalid_header_fields = each.value.drop_invalid_header_fields
  desync_mitigation_mode     = each.value.desync_mitigation_mode
  tags                       = each.value.tags

  dynamic "access_logs" {
    for_each = each.value.access_logs != null ? [each.value.access_logs] : []
    content {
      bucket  = access_logs.value.bucket
      prefix  = access_logs.value.prefix
      enabled = access_logs.value.enabled
    }
  }
}

# 2. Target Groups (padrão IP para ECS Fargate)
resource "aws_lb_target_group" "this" {
  for_each = local.target_groups

  name                 = each.value.name
  region               = each.value.region
  vpc_id               = each.value.vpc_id
  port                 = each.value.port
  protocol             = each.value.protocol
  protocol_version     = each.value.protocol_version
  target_type          = each.value.target_type
  deregistration_delay = each.value.deregistration_delay
  tags                 = each.value.tags

  health_check {
    enabled             = each.value.health_check.enabled
    path                = each.value.health_check.path
    port                = each.value.health_check.port
    protocol            = each.value.health_check.protocol
    matcher             = each.value.health_check.matcher
    interval            = each.value.health_check.interval
    timeout             = each.value.health_check.timeout
    healthy_threshold   = each.value.health_check.healthy_threshold
    unhealthy_threshold = each.value.health_check.unhealthy_threshold
  }

  dynamic "stickiness" {
    for_each = each.value.stickiness != null ? [each.value.stickiness] : []
    content {
      enabled         = stickiness.value.enabled
      type            = stickiness.value.type
      cookie_duration = stickiness.value.cookie_duration
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

# 3. Listeners (HTTP redirect ou HTTPS com TLS 1.3)
resource "aws_lb_listener" "this" {
  for_each = local.listeners

  load_balancer_arn = aws_lb.this[each.value.alb_key].arn
  region            = each.value.region
  port              = each.value.port
  protocol          = each.value.protocol
  ssl_policy        = each.value.ssl_policy
  certificate_arn   = each.value.certificate_arn
  tags              = each.value.tags

  default_action {
    type = each.value.default_action.type

    target_group_arn = each.value.default_action.type == "forward" ? (
      each.value.default_action.target_group_key != null
      ? aws_lb_target_group.this["${each.value.alb_key}|${each.value.default_action.target_group_key}"].arn
      : each.value.default_action.target_group_arn
    ) : null

    dynamic "redirect" {
      for_each = each.value.default_action.type == "redirect" ? [each.value.default_action.redirect] : []
      content {
        port        = redirect.value.port
        protocol    = redirect.value.protocol
        status_code = redirect.value.status_code
      }
    }

    dynamic "fixed_response" {
      for_each = each.value.default_action.type == "fixed-response" ? [each.value.default_action.fixed_response] : []
      content {
        content_type = fixed_response.value.content_type
        message_body = fixed_response.value.message_body
        status_code  = fixed_response.value.status_code
      }
    }
  }
}

# 4. Regras de roteamento por Host / Path / Header
resource "aws_lb_listener_rule" "this" {
  for_each = local.listener_rules

  listener_arn = aws_lb_listener.this[each.value.listener_id_key].arn
  region       = each.value.region
  priority     = each.value.priority
  tags         = each.value.tags

  action {
    type = "forward"
    target_group_arn = (
      each.value.target_group_key != null
      ? aws_lb_target_group.this["${each.value.alb_key}|${each.value.target_group_key}"].arn
      : each.value.target_group_arn
    )
  }

  dynamic "condition" {
    for_each = length(each.value.host_headers) > 0 ? [each.value.host_headers] : []
    content {
      host_header {
        values = condition.value
      }
    }
  }

  dynamic "condition" {
    for_each = length(each.value.path_patterns) > 0 ? [each.value.path_patterns] : []
    content {
      path_pattern {
        values = condition.value
      }
    }
  }

  dynamic "condition" {
    for_each = each.value.http_headers
    content {
      http_header {
        http_header_name = condition.value.name
        values           = condition.value.values
      }
    }
  }
}

# 5. Associação opcional com AWS WAFv2 Regional
resource "aws_wafv2_web_acl_association" "this" {
  for_each = local.waf_associations

  resource_arn = aws_lb.this[each.key].arn
  web_acl_arn  = each.value.waf_acl_arn
  region       = each.value.region
}
