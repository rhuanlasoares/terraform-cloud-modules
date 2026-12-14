output "serverless_neg_ids" {
  description = "Mapa com o ID de cada Serverless NEG criado"
  value       = { for k, v in google_compute_region_network_endpoint_group.serverless_neg : k => v.id }
}

output "external_lbs" {
  description = "Mapa completo com metadados de cada External Application Load Balancer criado"
  value = {
    for k, v in local.external_lbs : k => {
      ip_address          = try(google_compute_global_address.external_ip[k].address, v.ip_address)
      https_forwarding_id = google_compute_global_forwarding_rule.external_https[k].id
      url_map_id          = google_compute_url_map.external[k].id
    }
  }
}

output "external_ip_addresses" {
  description = "Mapa com o IP público Anycast alocado para cada External LB"
  value = {
    for k, v in google_compute_global_address.external_ip : k => v.address
  }
}

output "internal_lbs" {
  description = "Mapa completo com metadados de cada Internal Application Load Balancer criado"
  value = {
    for k, v in google_compute_forwarding_rule.internal : k => {
      id         = v.id
      ip_address = v.ip_address
      url_map_id = google_compute_region_url_map.internal[k].id
    }
  }
}
