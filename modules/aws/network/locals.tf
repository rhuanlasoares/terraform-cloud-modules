locals {
  # Filtrando VPCs que solicitaram Internet Gateway
  igws = {
    for vpc_name, vpc_config in var.networks : vpc_name => {
      tags = merge(var.default_tags, vpc_config.tags)
    } if vpc_config.create_igw
  }

  # Achatando as Subnets
  subnets = merge([
    for vpc_name, vpc_config in var.networks : {
      for sub_name, sub_config in vpc_config.subnets :
      "${vpc_name}-${sub_name}" => {
        vpc_name                = vpc_name
        sub_name                = sub_name
        cidr_block              = sub_config.cidr_block
        availability_zone       = sub_config.availability_zone
        map_public_ip_on_launch = sub_config.map_public_ip_on_launch
        tags                    = merge(var.default_tags, vpc_config.tags, sub_config.tags)
      }
    }
  ]...)

  # Achatando os NAT Gateways
  nat_gateways = merge([
    for vpc_name, vpc_config in var.networks : {
      for nat_name, nat_config in vpc_config.nat_gateways :
      "${vpc_name}-${nat_name}" => {
        vpc_name    = vpc_name
        nat_name    = nat_name
        subnet_name = nat_config.subnet_name
        tags        = merge(var.default_tags, vpc_config.tags, nat_config.tags)
      }
    }
  ]...)

  # Achatando as Route Tables
  route_tables = merge([
    for vpc_name, vpc_config in var.networks : {
      for rt_name, rt_config in vpc_config.route_tables :
      "${vpc_name}-${rt_name}" => {
        vpc_name = vpc_name
        rt_name  = rt_name
        tags     = merge(var.default_tags, vpc_config.tags, rt_config.tags)
      }
    }
  ]...)

  # Achatando as Rotas individuais dentro de cada Route Table
  routes = merge([
    for vpc_name, vpc_config in var.networks : merge([
      for rt_name, rt_config in vpc_config.route_tables : {
        for idx, route in rt_config.routes :
        "${vpc_name}-${rt_name}-route-${idx}" => {
          vpc_name               = vpc_name
          rt_key                 = "${vpc_name}-${rt_name}"
          destination_cidr_block = route.destination_cidr_block
          use_igw                = route.use_igw
          nat_gateway_name       = route.nat_gateway_name
        }
      }
    ]...)
  ]...)

  # Achatando as Associações entre Route Tables e Subnets
  rt_associations = merge([
    for vpc_name, vpc_config in var.networks : merge([
      for rt_name, rt_config in vpc_config.route_tables : {
        for sub_name in rt_config.subnet_names :
        "${vpc_name}-${rt_name}-${sub_name}" => {
          rt_key  = "${vpc_name}-${rt_name}"
          sub_key = "${vpc_name}-${sub_name}"
        }
      }
    ]...)
  ]...)
}
