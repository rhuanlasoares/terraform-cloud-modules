locals {
  certificates = {
    for k, c in var.certificates : k => {
      domain_name               = c.domain_name
      subject_alternative_names = c.subject_alternative_names
      validation_method         = c.validation_method
      key_algorithm             = c.key_algorithm
      region                    = c.region
      route53_zone_id           = c.route53_zone_id
      validate_certificate      = c.validate_certificate
      validation_record_ttl     = c.validation_record_ttl
      all_domains               = distinct(concat([c.domain_name], tolist(c.subject_alternative_names)))
      tags = merge(var.default_tags, c.tags, {
        Name = c.domain_name
      })
    }
  }

  validation_records = merge([
    for cert_key, cert in local.certificates : (
      cert.route53_zone_id != null && cert.validation_method == "DNS" ? {
        for domain in cert.all_domains :
        "${cert_key}|${domain}" => {
          cert_key    = cert_key
          domain_name = domain
          zone_id     = cert.route53_zone_id
          ttl         = cert.validation_record_ttl
        }
      } : {}
    )
  ]...)

  validations = {
    for cert_key, cert in local.certificates : cert_key => {
      region = cert.region
    } if cert.route53_zone_id != null && cert.validation_method == "DNS" && cert.validate_certificate
  }
}
