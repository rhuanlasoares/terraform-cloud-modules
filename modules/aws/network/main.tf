# 1. VPC
resource "aws_vpc" "vpc" {
  for_each             = var.networks
  cidr_block           = each.value.cidr_block
  enable_dns_support   = each.value.enable_dns_support
  enable_dns_hostnames = each.value.enable_dns_hostnames

  tags = merge(var.default_tags, each.value.tags, {
    Name = each.key
  })
}

# 2. Internet Gateway (Condicional)
resource "aws_internet_gateway" "igw" {
  for_each = local.igws
  vpc_id   = aws_vpc.vpc[each.key].id

  tags = merge(each.value.tags, {
    Name = "${each.key}-igw"
  })
}

# 3. Subnets
resource "aws_subnet" "subnet" {
  for_each                = local.subnets
  vpc_id                  = aws_vpc.vpc[each.value.vpc_name].id
  cidr_block              = each.value.cidr_block
  availability_zone       = each.value.availability_zone
  map_public_ip_on_launch = each.value.map_public_ip_on_launch

  tags = merge(each.value.tags, {
    Name = each.value.sub_name
  })
}

# 4. Elastic IPs para os NAT Gateways
resource "aws_eip" "nat_eip" {
  for_each = local.nat_gateways
  domain   = "vpc"

  tags = merge(each.value.tags, {
    Name = "${each.value.nat_name}-eip"
  })

  depends_on = [aws_internet_gateway.igw]
}

# 5. NAT Gateways
resource "aws_nat_gateway" "nat" {
  for_each      = local.nat_gateways
  allocation_id = aws_eip.nat_eip[each.key].id
  subnet_id     = aws_subnet.subnet["${each.value.vpc_name}-${each.value.subnet_name}"].id

  tags = merge(each.value.tags, {
    Name = each.value.nat_name
  })

  depends_on = [aws_internet_gateway.igw]
}

# 6. Route Tables
resource "aws_route_table" "rt" {
  for_each = local.route_tables
  vpc_id   = aws_vpc.vpc[each.value.vpc_name].id

  tags = merge(each.value.tags, {
    Name = each.value.rt_name
  })
}

# 7. Rotas (IGW ou NAT Gateway)
resource "aws_route" "route" {
  for_each               = local.routes
  route_table_id         = aws_route_table.rt[each.value.rt_key].id
  destination_cidr_block = each.value.destination_cidr_block

  gateway_id     = each.value.use_igw ? aws_internet_gateway.igw[each.value.vpc_name].id : null
  nat_gateway_id = each.value.nat_gateway_name != null ? aws_nat_gateway.nat["${each.value.vpc_name}-${each.value.nat_gateway_name}"].id : null
}

# 8. Associações de Route Table com Subnets
resource "aws_route_table_association" "rta" {
  for_each       = local.rt_associations
  subnet_id      = aws_subnet.subnet[each.value.sub_key].id
  route_table_id = aws_route_table.rt[each.value.rt_key].id
}
