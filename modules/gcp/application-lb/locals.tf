locals {
  serverless_negs = {
    for k, n in var.serverless_negs : k => {
      project_id             = n.project_id
      region                 = n.region
      name                   = coalesce(n.name, k)
      cloud_run_service_name = n.cloud_run_service_name
    }
  }

  external_lbs = {
    for k, lb in var.external_lbs : k => {
      project_id               = lb.project_id
      name                     = coalesce(lb.name, k)
      create_static_ip         = lb.create_static_ip
      ip_address               = lb.ip_address
      managed_ssl_domains      = tolist(lb.managed_ssl_domains)
      existing_certificate_ids = lb.existing_certificate_ids
      enable_http_redirect     = lb.enable_http_redirect
      default_backend_key      = lb.default_backend_key
      host_rules               = lb.host_rules
      path_matchers            = lb.path_matchers
      labels                   = merge(var.default_labels, lb.labels)
    }
  }

  external_backends = merge([
    for lb_key, lb in local.external_lbs : {
      for bk, b in var.external_lbs[lb_key].backends :
      "${lb_key}|${bk}" => {
        lb_key                  = lb_key
        backend_key             = bk
        project_id              = lb.project_id
        name                    = "${lb.name}-${bk}-be"
        serverless_neg_key      = b.serverless_neg_key
        serverless_neg_id       = b.serverless_neg_id
        protocol                = b.protocol
        security_policy         = b.security_policy
        enable_cdn              = b.enable_cdn
        custom_response_headers = b.custom_response_headers
        custom_request_headers  = b.custom_request_headers
        log_enable              = b.log_enable
        log_sample_rate         = b.log_sample_rate
        iap                     = b.iap
      }
    }
  ]...)

  internal_lbs = {
    for k, lb in var.internal_lbs : k => {
      project_id          = lb.project_id
      region              = lb.region
      name                = coalesce(lb.name, k)
      network             = lb.network
      subnetwork          = lb.subnetwork
      ip_address          = lb.ip_address
      port                = lb.port
      ssl_certificate_ids = lb.ssl_certificate_ids
      default_backend_key = lb.default_backend_key
      host_rules          = lb.host_rules
      path_matchers       = lb.path_matchers
      labels              = merge(var.default_labels, lb.labels)
    }
  }

  internal_backends = merge([
    for lb_key, lb in local.internal_lbs : {
      for bk, b in var.internal_lbs[lb_key].backends :
      "${lb_key}|${bk}" => {
        lb_key             = lb_key
        backend_key        = bk
        project_id         = lb.project_id
        region             = lb.region
        name               = "${lb.name}-${bk}-rbe"
        serverless_neg_key = b.serverless_neg_key
        serverless_neg_id  = b.serverless_neg_id
        protocol           = b.protocol
        security_policy    = b.security_policy
        log_enable         = b.log_enable
        log_sample_rate    = b.log_sample_rate
      }
    }
  ]...)
}
