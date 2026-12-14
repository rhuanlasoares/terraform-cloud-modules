# VPC Firewall Rules
resource "google_compute_firewall" "this" {
  for_each = local.firewalls

  project                 = each.value.project_id
  network                 = each.value.network
  name                    = each.value.name
  description             = each.value.description
  direction               = each.value.direction
  priority                = each.value.priority
  disabled                = each.value.disabled
  source_ranges           = each.value.source_ranges
  destination_ranges      = each.value.destination_ranges
  source_tags             = each.value.source_tags
  source_service_accounts = each.value.source_service_accounts
  target_tags             = each.value.target_tags
  target_service_accounts = each.value.target_service_accounts

  dynamic "allow" {
    for_each = each.value.allow
    content {
      protocol = allow.value.protocol
      ports    = length(allow.value.ports) > 0 ? allow.value.ports : null
    }
  }

  dynamic "deny" {
    for_each = each.value.deny
    content {
      protocol = deny.value.protocol
      ports    = length(deny.value.ports) > 0 ? deny.value.ports : null
    }
  }

  dynamic "log_config" {
    for_each = each.value.log_metadata != null ? [each.value.log_metadata] : []
    content {
      metadata = log_config.value
    }
  }
}
