locals {
  # Achatando as subnets
  subnets = merge([
    for vpc_name, vpc_config in var.networks : {
      for subnet_name, subnet_config in vpc_config.subnets :
      "${vpc_name}-${subnet_name}" => {
        network_name             = vpc_name
        subnet_name              = subnet_name
        project_id               = vpc_config.project_id
        region                   = subnet_config.region
        ip_cidr_range            = subnet_config.ip_cidr_range
        private_ip_google_access = subnet_config.purpose == "PRIVATE" ? coalesce(subnet_config.private_ip_google_access, true) : subnet_config.private_ip_google_access
        purpose                  = subnet_config.purpose
        role                     = subnet_config.role
      }
    }
  ]...)

  # Filtrando VPCs que solicitaram PSA
  psa_configs = {
    for vpc_name, vpc_config in var.networks : vpc_name => {
      network_name  = vpc_name
      project_id    = vpc_config.project_id
      address       = vpc_config.psa.address
      prefix_length = vpc_config.psa.prefix_length
      labels        = merge(var.default_labels, vpc_config.labels, vpc_config.psa.labels)
    } if vpc_config.psa != null
  }

  # Achatando os routers
  routers = merge([
    for vpc_name, vpc_config in var.networks : {
      for router_name, router_config in vpc_config.routers :
      "${vpc_name}-${router_name}" => {
        network_name = vpc_name
        router_name  = router_name
        project_id   = vpc_config.project_id
        region       = router_config.region
        asn          = router_config.asn
      }
    }
  ]...)

  # Achatando os NATs
  nats = merge([
    for vpc_name, vpc_config in var.networks : {
      for nat_name, nat_config in vpc_config.nats :
      "${vpc_name}-${nat_name}" => {
        network_name                       = vpc_name
        nat_name                           = nat_name
        project_id                         = vpc_config.project_id
        router_name                        = nat_config.router_name
        region                             = nat_config.region
        source_subnetwork_ip_ranges_to_nat = nat_config.source_subnetwork_ip_ranges_to_nat
      }
    }
  ]...)
}
