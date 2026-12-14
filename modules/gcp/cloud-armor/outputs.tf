output "security_policies" {
  description = "Mapa completo com metadados de cada política Cloud Armor criada"
  value = {
    for k, v in google_compute_security_policy.this : k => {
      id          = v.id
      name        = v.name
      self_link   = v.self_link
      fingerprint = v.fingerprint
    }
  }
}

output "ids" {
  description = "Mapa com o ID de cada política Cloud Armor criada"
  value       = { for k, v in google_compute_security_policy.this : k => v.id }
}

output "self_links" {
  description = "Mapa com o self_link de cada política Cloud Armor criada"
  value       = { for k, v in google_compute_security_policy.this : k => v.self_link }
}
