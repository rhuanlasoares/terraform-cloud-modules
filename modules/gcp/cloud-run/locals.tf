locals {
  services = {
    for k, s in var.services : k => {
      project_id                       = s.project_id
      location                         = s.location
      name                             = coalesce(s.name, k)
      description                      = s.description
      exposure                         = s.exposure
      ingress                          = coalesce(s.ingress, s.exposure == "backend" ? "INGRESS_TRAFFIC_INTERNAL_ONLY" : "INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER")
      default_uri_disabled             = s.default_uri_disabled != null ? s.default_uri_disabled : (s.exposure == "frontend")
      invoker_iam_disabled             = s.invoker_iam_disabled != null ? s.invoker_iam_disabled : (s.exposure == "frontend")
      deletion_protection              = s.deletion_protection
      service_account                  = s.service_account
      execution_environment            = s.execution_environment
      timeout                          = s.timeout
      max_instance_request_concurrency = s.max_instance_request_concurrency
      scaling                          = s.scaling
      vpc_access                       = s.vpc_access
      containers                       = s.containers
      labels = merge(var.default_labels, s.labels, {
        exposure = s.exposure
      })
    }
  }

  iam_invokers = merge([
    for svc_key, svc in var.services : merge([
      for inv_key, inv in svc.iam_invokers : {
        for role in inv.roles :
        "${svc_key}|${inv_key}|${role}" => {
          svc_key   = svc_key
          role      = role
          member    = inv.member
          condition = inv.condition
        }
      }
    ]...)
  ]...)
}
