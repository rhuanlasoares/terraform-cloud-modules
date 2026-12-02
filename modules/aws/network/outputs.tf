output "vpc_ids" {
  description = "Mapa com o ID de cada VPC criada"
  value       = { for k, v in aws_vpc.vpc : k => v.id }
}

output "subnet_ids" {
  description = "Mapa com o ID de cada Subnet criada (chave: vpc-subnet)"
  value       = { for k, v in aws_subnet.subnet : k => v.id }
}

output "nat_gateway_public_ips" {
  description = "IPs públicos alocados para os NAT Gateways"
  value       = { for k, v in aws_eip.nat_eip : k => v.public_ip }
}
