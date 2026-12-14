# 1. Certificados ACM
resource "aws_acm_certificate" "this" {
  for_each = local.certificates

  domain_name               = each.value.domain_name
  subject_alternative_names = length(each.value.subject_alternative_names) > 0 ? tolist(each.value.subject_alternative_names) : null
  validation_method         = each.value.validation_method
  key_algorithm             = each.value.key_algorithm
  region                    = each.value.region
  tags                      = each.value.tags

  lifecycle {
    create_before_destroy = true
  }
}

# 2. Registros DNS de validação no Route53 (Opcional)
resource "aws_route53_record" "validation" {
  for_each = local.validation_records

  allow_overwrite = true
  zone_id         = each.value.zone_id
  name            = one([for dvo in aws_acm_certificate.this[each.value.cert_key].domain_validation_options : dvo.resource_record_name if dvo.domain_name == each.value.domain_name])
  type            = one([for dvo in aws_acm_certificate.this[each.value.cert_key].domain_validation_options : dvo.resource_record_type if dvo.domain_name == each.value.domain_name])
  records         = [one([for dvo in aws_acm_certificate.this[each.value.cert_key].domain_validation_options : dvo.resource_record_value if dvo.domain_name == each.value.domain_name])]
  ttl             = each.value.ttl
}

# 3. Aguarda validação completa do certificado quando gerenciado via Route53
resource "aws_acm_certificate_validation" "this" {
  for_each = local.validations

  certificate_arn = aws_acm_certificate.this[each.key].arn
  region          = each.value.region
  validation_record_fqdns = [
    for rk, rv in local.validation_records :
    aws_route53_record.validation[rk].fqdn
    if rv.cert_key == each.key
  ]
}
