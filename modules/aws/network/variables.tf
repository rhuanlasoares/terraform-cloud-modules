variable "default_tags" {
  description = "Tags padrão aplicadas a todos os recursos AWS que suportam tags"
  type        = map(string)
  default     = {}
}

variable "networks" {
  description = "Mapa contendo a configuração das VPCs na AWS e seus recursos opcionais (IGW, Subnets, NAT Gateways, Route Tables)"
  type = map(object({
    cidr_block           = string
    enable_dns_support   = optional(bool, true)
    enable_dns_hostnames = optional(bool, true)
    create_igw           = optional(bool, false)
    tags                 = optional(map(string), {})

    # Subnets (Zonais)
    subnets = optional(map(object({
      cidr_block              = string
      availability_zone       = string
      map_public_ip_on_launch = optional(bool, false)
      tags                    = optional(map(string), {})
    })), {})

    # NAT Gateways (Aloca automaticamente o EIP e aponta para uma subnet pública)
    nat_gateways = optional(map(object({
      subnet_name = string
      tags        = optional(map(string), {})
    })), {})

    # Route Tables e associações explícitas
    route_tables = optional(map(object({
      subnet_names = optional(list(string), [])
      routes = optional(list(object({
        destination_cidr_block = string
        use_igw                = optional(bool, false)
        nat_gateway_name       = optional(string, null)
      })), [])
      tags = optional(map(string), {})
    })), {})
  }))
  default = {}

  # Validação 1: Impede rota para IGW se create_igw = false
  validation {
    condition = alltrue(flatten([
      for vpc_name, vpc in var.networks : [
        for rt_name, rt in vpc.route_tables : [
          for route in rt.routes :
          route.use_igw ? vpc.create_igw : true
        ]
      ]
    ]))
    error_message = "Erro de configuração: Uma rota definiu 'use_igw = true', mas 'create_igw' está falso na VPC."
  }

  # Validação 2: Garante que o NAT Gateway aponte para uma subnet declarada na mesma VPC
  validation {
    condition = alltrue(flatten([
      for vpc_name, vpc in var.networks : [
        for nat_name, nat in vpc.nat_gateways :
        contains(keys(vpc.subnets), nat.subnet_name)
      ]
    ]))
    error_message = "Erro de configuração: Todo NAT Gateway precisa referenciar uma 'subnet_name' válida declarada na mesma VPC."
  }

  # Validação 3: Garante que a rota aponte para um NAT Gateway declarado na mesma VPC
  validation {
    condition = alltrue(flatten([
      for vpc_name, vpc in var.networks : [
        for rt_name, rt in vpc.route_tables : [
          for route in rt.routes :
          route.nat_gateway_name != null ? contains(keys(vpc.nat_gateways), route.nat_gateway_name) : true
        ]
      ]
    ]))
    error_message = "Erro de configuração: Uma rota referenciou um 'nat_gateway_name' inexistente na VPC."
  }

  # Validação 4: Garante que as subnets associadas à Route Table existam na VPC
  validation {
    condition = alltrue(flatten([
      for vpc_name, vpc in var.networks : [
        for rt_name, rt in vpc.route_tables : [
          for sub_name in rt.subnet_names :
          contains(keys(vpc.subnets), sub_name)
        ]
      ]
    ]))
    error_message = "Erro de configuração: Uma Route Table tentou associar uma subnet inexistente na VPC."
  }
}
