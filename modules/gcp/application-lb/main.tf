# 1. Serverless NEGs para serviços Cloud Run
resource "google_compute_region_network_endpoint_group" "serverless_neg" {
  for_each = local.serverless_negs

  project               = each.value.project_id
  region                = each.value.region
  name                  = each.value.name
  network_endpoint_type = "SERVERLESS"

  cloud_run {
    service = each.value.cloud_run_service_name
  }
}

# ==============================================================================
# GLOBAL EXTERNAL APPLICATION LOAD BALANCER (Frontend Exposure)
# ==============================================================================

# 2. IP Estático Global Anycast (Opcional)
resource "google_compute_global_address" "external_ip" {
  for_each = { for k, v in local.external_lbs : k => v if v.create_static_ip }

  project = each.value.project_id
  name    = "${each.value.name}-ip"
  labels  = each.value.labels
}

# 3. Certificado SSL Gerenciado pelo Google (Opcional)
resource "google_compute_managed_ssl_certificate" "external_cert" {
  for_each = { for k, v in local.external_lbs : k => v if length(v.managed_ssl_domains) > 0 }

  project = each.value.project_id
  name    = "${each.value.name}-cert"

  managed {
    domains = each.value.managed_ssl_domains
  }

  lifecycle {
    create_before_destroy = true
  }
}

# 4. Global Backend Services (com Cloud Armor, Security Headers, CDN e IAP opcionais)
resource "google_compute_backend_service" "external" {
  for_each = local.external_backends

  project                 = each.value.project_id
  name                    = each.value.name
  protocol                = each.value.protocol
  load_balancing_scheme   = "EXTERNAL_MANAGED"
  security_policy         = each.value.security_policy
  enable_cdn              = each.value.enable_cdn
  custom_response_headers = length(each.value.custom_response_headers) > 0 ? each.value.custom_response_headers : null
  custom_request_headers  = length(each.value.custom_request_headers) > 0 ? each.value.custom_request_headers : null

  backend {
    group = (
      each.value.serverless_neg_key != null
      ? google_compute_region_network_endpoint_group.serverless_neg[each.value.serverless_neg_key].id
      : each.value.serverless_neg_id
    )
  }

  log_config {
    enable      = each.value.log_enable
    sample_rate = each.value.log_enable ? each.value.log_sample_rate : null
  }

  dynamic "iap" {
    for_each = each.value.iap != null ? [each.value.iap] : []
    content {
      enabled              = iap.value.enabled
      oauth2_client_id     = iap.value.oauth2_client_id
      oauth2_client_secret = iap.value.oauth2_client_secret
    }
  }
}

# 5. URL Map principal (HTTPS)
resource "google_compute_url_map" "external" {
  for_each = local.external_lbs

  project         = each.value.project_id
  name            = each.value.name
  default_service = google_compute_backend_service.external["${each.key}|${each.value.default_backend_key}"].id

  dynamic "host_rule" {
    for_each = each.value.host_rules
    content {
      hosts        = tolist(host_rule.value.hosts)
      path_matcher = host_rule.value.path_matcher
    }
  }

  dynamic "path_matcher" {
    for_each = each.value.path_matchers
    content {
      name            = path_matcher.key
      default_service = google_compute_backend_service.external["${each.key}|${path_matcher.value.default_backend_key}"].id

      dynamic "path_rule" {
        for_each = path_matcher.value.path_rules
        content {
          paths   = tolist(path_rule.value.paths)
          service = google_compute_backend_service.external["${each.key}|${path_rule.value.backend_key}"].id
        }
      }
    }
  }
}

# 6. Target HTTPS Proxy + Global Forwarding Rule (443)
resource "google_compute_target_https_proxy" "external" {
  for_each = local.external_lbs

  project = each.value.project_id
  name    = "${each.value.name}-https-proxy"
  url_map = google_compute_url_map.external[each.key].id
  ssl_certificates = concat(
    length(each.value.managed_ssl_domains) > 0 ? [google_compute_managed_ssl_certificate.external_cert[each.key].id] : [],
    each.value.existing_certificate_ids
  )
}

resource "google_compute_global_forwarding_rule" "external_https" {
  for_each = local.external_lbs

  project               = each.value.project_id
  name                  = "${each.value.name}-https-fr"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  target                = google_compute_target_https_proxy.external[each.key].id
  ip_address            = each.value.create_static_ip ? google_compute_global_address.external_ip[each.key].address : each.value.ip_address
  port_range            = "443"
  labels                = each.value.labels
}

# 7. Redirecionamento automático HTTP (80) -> HTTPS (443)
resource "google_compute_url_map" "external_http_redirect" {
  for_each = { for k, v in local.external_lbs : k => v if v.enable_http_redirect }

  project = each.value.project_id
  name    = "${each.value.name}-http-redirect"

  default_url_redirect {
    https_redirect         = true
    strip_query            = false
    redirect_response_code = "MOVED_PERMANENTLY_DEFAULT"
  }
}

resource "google_compute_target_http_proxy" "external_http_redirect" {
  for_each = { for k, v in local.external_lbs : k => v if v.enable_http_redirect }

  project = each.value.project_id
  name    = "${each.value.name}-http-proxy"
  url_map = google_compute_url_map.external_http_redirect[each.key].id
}

resource "google_compute_global_forwarding_rule" "external_http_redirect" {
  for_each = { for k, v in local.external_lbs : k => v if v.enable_http_redirect }

  project               = each.value.project_id
  name                  = "${each.value.name}-http-fr"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  target                = google_compute_target_http_proxy.external_http_redirect[each.key].id
  ip_address            = each.value.create_static_ip ? google_compute_global_address.external_ip[each.key].address : each.value.ip_address
  port_range            = "80"
  labels                = each.value.labels
}

# ==============================================================================
# REGIONAL INTERNAL APPLICATION LOAD BALANCER (Opcional para roteamento interno L7)
# ==============================================================================

resource "google_compute_region_backend_service" "internal" {
  for_each = local.internal_backends

  project               = each.value.project_id
  region                = each.value.region
  name                  = each.value.name
  protocol              = each.value.protocol
  load_balancing_scheme = "INTERNAL_MANAGED"
  security_policy       = each.value.security_policy

  backend {
    group = (
      each.value.serverless_neg_key != null
      ? google_compute_region_network_endpoint_group.serverless_neg[each.value.serverless_neg_key].id
      : each.value.serverless_neg_id
    )
  }

  log_config {
    enable      = each.value.log_enable
    sample_rate = each.value.log_enable ? each.value.log_sample_rate : null
  }
}

resource "google_compute_region_url_map" "internal" {
  for_each = local.internal_lbs

  project         = each.value.project_id
  region          = each.value.region
  name            = each.value.name
  default_service = google_compute_region_backend_service.internal["${each.key}|${each.value.default_backend_key}"].id

  dynamic "host_rule" {
    for_each = each.value.host_rules
    content {
      hosts        = tolist(host_rule.value.hosts)
      path_matcher = host_rule.value.path_matcher
    }
  }

  dynamic "path_matcher" {
    for_each = each.value.path_matchers
    content {
      name            = path_matcher.key
      default_service = google_compute_region_backend_service.internal["${each.key}|${path_matcher.value.default_backend_key}"].id

      dynamic "path_rule" {
        for_each = path_matcher.value.path_rules
        content {
          paths   = tolist(path_rule.value.paths)
          service = google_compute_region_backend_service.internal["${each.key}|${path_rule.value.backend_key}"].id
        }
      }
    }
  }
}

resource "google_compute_region_target_https_proxy" "internal" {
  for_each = { for k, v in local.internal_lbs : k => v if length(v.ssl_certificate_ids) > 0 }

  project          = each.value.project_id
  region           = each.value.region
  name             = "${each.value.name}-https-proxy"
  url_map          = google_compute_region_url_map.internal[each.key].id
  ssl_certificates = each.value.ssl_certificate_ids
}

resource "google_compute_region_target_http_proxy" "internal" {
  for_each = { for k, v in local.internal_lbs : k => v if length(v.ssl_certificate_ids) == 0 }

  project = each.value.project_id
  region  = each.value.region
  name    = "${each.value.name}-http-proxy"
  url_map = google_compute_region_url_map.internal[each.key].id
}

resource "google_compute_forwarding_rule" "internal" {
  for_each = local.internal_lbs

  project               = each.value.project_id
  region                = each.value.region
  name                  = "${each.value.name}-fr"
  load_balancing_scheme = "INTERNAL_MANAGED"
  ip_protocol           = "TCP"
  port_range            = tostring(each.value.port)
  network               = each.value.network
  subnetwork            = each.value.subnetwork
  ip_address            = each.value.ip_address
  network_tier          = "PREMIUM"
  labels                = each.value.labels
  target = (
    length(each.value.ssl_certificate_ids) > 0
    ? google_compute_region_target_https_proxy.internal[each.key].id
    : google_compute_region_target_http_proxy.internal[each.key].id
  )
}
