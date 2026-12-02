mock_provider "aws" {}

# Cenário 1: VPC isolada (sem IGW, sem NAT, sem Route Tables extras)
run "cria_vpc_isolada_sem_igw" {
  command = plan

  variables {
    networks = {
      "vpc-isolated" = {
        cidr_block = "10.20.0.0/16"
        create_igw = false
        subnets = {
          "db-1a" = {
            cidr_block        = "10.20.1.0/24"
            availability_zone = "us-east-1a"
          }
        }
      }
    }
  }

  assert {
    condition     = length(aws_vpc.vpc) == 1
    error_message = "A VPC deveria ter sido planejada."
  }

  assert {
    condition     = length(aws_internet_gateway.igw) == 0
    error_message = "O Internet Gateway não deve ser criado quando create_igw = false."
  }

  assert {
    condition     = length(aws_nat_gateway.nat) == 0 && length(aws_eip.nat_eip) == 0
    error_message = "NAT Gateway e EIP não devem ser criados quando omitidos."
  }
}

# Cenário 2: Topologia pública + privada completa
run "cria_topologia_publica_e_privada" {
  command = plan

  variables {
    default_tags = {
      managed_by = "terraform"
      env        = "default"
    }
    networks = {
      "vpc-full" = {
        cidr_block = "10.0.0.0/16"
        create_igw = true
        tags = {
          env = "prod"
        }
        subnets = {
          "pub-1a"  = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a", map_public_ip_on_launch = true, tags = { tier = "public" } }
          "priv-1a" = { cidr_block = "10.0.2.0/24", availability_zone = "us-east-1a" }
        }
        nat_gateways = {
          "nat-1a" = { subnet_name = "pub-1a" }
        }
        route_tables = {
          "rt-pub"  = { subnet_names = ["pub-1a"], routes = [{ destination_cidr_block = "0.0.0.0/0", use_igw = true }] }
          "rt-priv" = { subnet_names = ["priv-1a"], routes = [{ destination_cidr_block = "0.0.0.0/0", nat_gateway_name = "nat-1a" }] }
        }
      }
    }
  }

  assert {
    condition     = aws_vpc.vpc["vpc-full"].tags["managed_by"] == "terraform" && aws_vpc.vpc["vpc-full"].tags["env"] == "prod"
    error_message = "A VPC deveria mesclar default_tags com as tags da VPC."
  }

  assert {
    condition     = aws_subnet.subnet["vpc-full-pub-1a"].tags["managed_by"] == "terraform" && aws_subnet.subnet["vpc-full-pub-1a"].tags["env"] == "prod" && aws_subnet.subnet["vpc-full-pub-1a"].tags["tier"] == "public"
    error_message = "A subnet deveria mesclar default_tags, tags da VPC e tags da subnet."
  }

  assert {
    condition     = length(aws_internet_gateway.igw) == 1
    error_message = "O Internet Gateway deveria ser criado."
  }

  assert {
    condition     = length(aws_nat_gateway.nat) == 1 && length(aws_eip.nat_eip) == 1
    error_message = "Deveria criar exatamente 1 NAT Gateway e 1 EIP."
  }

  assert {
    condition     = length(aws_route_table_association.rta) == 2
    error_message = "Deveria associar as 2 subnets às suas respectivas Route Tables."
  }
}

# Cenário 3: Teste negativo (Rota usando IGW quando create_igw = false)
run "falha_rota_igw_desabilitado" {
  command = plan

  variables {
    networks = {
      "vpc-invalid-igw" = {
        cidr_block = "10.30.0.0/16"
        create_igw = false
        subnets = {
          "pub-1a" = { cidr_block = "10.30.1.0/24", availability_zone = "us-east-1a" }
        }
        route_tables = {
          "rt-pub" = {
            subnet_names = ["pub-1a"]
            routes       = [{ destination_cidr_block = "0.0.0.0/0", use_igw = true }]
          }
        }
      }
    }
  }

  expect_failures = [
    var.networks
  ]
}
