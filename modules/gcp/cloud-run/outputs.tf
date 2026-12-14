output "services" {
  description = "Mapa completo com metadados de cada serviço Cloud Run criado (pronto para consumo por Serverless NEG)"
  value = {
    for k, v in google_cloud_run_v2_service.this : k => {
      id       = v.id
      name     = v.name
      location = v.location
      project  = v.project
      uri      = v.uri
      exposure = local.services[k].exposure
    }
  }
}

output "ids" {
  description = "Mapa com o ID de cada serviço Cloud Run criado"
  value       = { for k, v in google_cloud_run_v2_service.this : k => v.id }
}

output "names" {
  description = "Mapa com o nome de cada serviço Cloud Run criado"
  value       = { for k, v in google_cloud_run_v2_service.this : k => v.name }
}

output "uris" {
  description = "Mapa com a URI de cada serviço Cloud Run criado"
  value       = { for k, v in google_cloud_run_v2_service.this : k => v.uri }
}
