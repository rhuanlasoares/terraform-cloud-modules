output "firewalls" {
  description = "Mapa completo com metadados de cada regra de firewall criada"
  value = {
    for k, v in google_compute_firewall.this : k => {
      id        = v.id
      name      = v.name
      self_link = v.self_link
    }
  }
}

output "ids" {
  description = "Mapa com o ID de cada regra de firewall criada"
  value       = { for k, v in google_compute_firewall.this : k => v.id }
}
