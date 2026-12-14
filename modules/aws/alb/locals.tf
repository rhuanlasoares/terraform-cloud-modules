locals {
  albs = {
    for k, a in var.albs : k => {
      name                       = coalesce(a.name, k)
      region                     = a.region
      vpc_id                     = a.vpc_id
      subnet_ids                 = tolist(a.subnet_ids)
      security_group_ids         = tolist(a.security_group_ids)
      internal                   = a.internal
      idle_timeout               = a.idle_timeout
      enable_deletion_protection = a.enable_deletion_protection
      drop_invalid_header_fields = a.drop_invalid_header_fields
      desync_mitigation_mode     = a.desync_mitigation_mode
      waf_acl_arn                = a.waf_acl_arn
      access_logs                = a.access_logs
      tags = merge(var.default_tags, a.tags, {
        Name = coalesce(a.name, k)
      })
    }
  }

  target_groups = merge([
    for alb_key, alb in var.albs : {
      for tg_key, tg in alb.target_groups :
      "${alb_key}|${tg_key}" => {
        alb_key              = alb_key
        tg_key               = tg_key
        name                 = coalesce(tg.name, substr("${alb_key}-${tg_key}", 0, 32))
        region               = alb.region
        vpc_id               = alb.vpc_id
        port                 = tg.port
        protocol             = tg.protocol
        protocol_version     = tg.protocol_version
        target_type          = tg.target_type
        deregistration_delay = tg.deregistration_delay
        health_check         = tg.health_check
        stickiness           = tg.stickiness
        tags = merge(var.default_tags, alb.tags, tg.tags, {
          Name = coalesce(tg.name, "${alb_key}-${tg_key}")
        })
      }
    }
  ]...)

  listeners = merge([
    for alb_key, alb in var.albs : {
      for l_key, l in alb.listeners :
      "${alb_key}|${l_key}" => {
        alb_key         = alb_key
        l_key           = l_key
        region          = alb.region
        port            = l.port
        protocol        = l.protocol
        ssl_policy      = l.protocol == "HTTPS" ? l.ssl_policy : null
        certificate_arn = l.protocol == "HTTPS" ? l.certificate_arn : null
        default_action  = l.default_action
        tags = merge(var.default_tags, alb.tags, l.tags, {
          Name = "${alb_key}-${l_key}"
        })
      }
    }
  ]...)

  listener_rules = merge([
    for alb_key, alb in var.albs : {
      for r_key, r in alb.listener_rules :
      "${alb_key}|${r_key}" => {
        alb_key          = alb_key
        listener_id_key  = "${alb_key}|${r.listener_key}"
        region           = alb.region
        priority         = r.priority
        target_group_key = r.target_group_key
        target_group_arn = r.target_group_arn
        host_headers     = r.host_headers
        path_patterns    = r.path_patterns
        http_headers     = r.http_headers
        tags = merge(var.default_tags, alb.tags, r.tags, {
          Name = "${alb_key}-${r_key}"
        })
      }
    }
  ]...)

  waf_associations = {
    for k, a in var.albs : k => {
      region      = a.region
      waf_acl_arn = a.waf_acl_arn
    } if a.waf_acl_arn != null
  }
}
