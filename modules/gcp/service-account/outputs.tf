output "service_accounts" {
  description = "Mapa completo com metadados de cada Service Account criada"
  value = {
    for k, v in google_service_account.this : k => {
      id        = v.id
      name      = v.name
      email     = v.email
      unique_id = v.unique_id
      member    = "serviceAccount:${v.email}"
    }
  }
}

output "emails" {
  description = "Mapa com o e-mail de cada Service Account criada"
  value       = { for k, v in google_service_account.this : k => v.email }
}

output "members" {
  description = "Mapa com o identificador IAM ('serviceAccount:<email>') de cada Service Account criada"
  value       = { for k, v in google_service_account.this : k => "serviceAccount:${v.email}" }
}

output "names" {
  description = "Mapa com o resource name ('projects/<project>/serviceAccounts/<email>') de cada Service Account criada"
  value       = { for k, v in google_service_account.this : k => v.name }
}
