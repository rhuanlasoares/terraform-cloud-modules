output "distributions" {
  description = "Mapa completo com metadados de cada distribuição CloudFront criada"
  value = {
    for k, v in aws_cloudfront_distribution.this : k => {
      id             = v.id
      arn            = v.arn
      domain_name    = v.domain_name
      hosted_zone_id = v.hosted_zone_id
    }
  }
}

output "vpc_origin_ids" {
  description = "Mapa com o ID de cada CloudFront VPC Origin criado"
  value       = { for k, v in aws_cloudfront_vpc_origin.this : k => v.id }
}

output "response_headers_policy_ids" {
  description = "Mapa com o ID de cada Response Headers Policy criada"
  value       = { for k, v in aws_cloudfront_response_headers_policy.this : k => v.id }
}

output "origin_access_control_ids" {
  description = "Mapa com o ID de cada Origin Access Control (OAC) criado"
  value       = { for k, v in aws_cloudfront_origin_access_control.this : k => v.id }
}
