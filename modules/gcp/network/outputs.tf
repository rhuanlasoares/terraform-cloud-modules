output "vpc_ids" {
  description = "Mapa com o ID de cada VPC criada"
  value       = { for k, v in google_compute_network.vpc : k => v.id }
}

output "subnet_ids" {
  description = "Mapa com o ID de cada Subnet criada"
  value       = { for k, v in google_compute_subnetwork.subnet : k => v.id }
}
