output "certificates" {
  description = "Mapa completo com metadados de cada certificado ACM (priorizando o ARN já validado quando disponível)"
  value = {
    for k, v in aws_acm_certificate.this : k => {
      id                        = v.id
      arn                       = try(aws_acm_certificate_validation.this[k].certificate_arn, v.arn)
      raw_arn                   = v.arn
      domain_name               = v.domain_name
      domain_validation_options = v.domain_validation_options
    }
  }
}

output "arns" {
  description = "Mapa com o ARN de cada certificado ACM (validado quando route53_zone_id e validate_certificate estão habilitados)"
  value = {
    for k, v in aws_acm_certificate.this :
    k => try(aws_acm_certificate_validation.this[k].certificate_arn, v.arn)
  }
}
