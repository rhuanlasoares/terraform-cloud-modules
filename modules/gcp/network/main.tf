# 1. VPC
resource "google_compute_network" "vpc" {
  for_each                        = var.networks
  name                            = each.key
  project                         = each.value.project_id
  description                     = each.value.description
  routing_mode                    = each.value.routing_mode
  auto_create_subnetworks         = each.value.auto_create_subnetworks
  delete_default_routes_on_create = each.value.delete_default_routes_on_create
}

# 2. Subnets
resource "google_compute_subnetwork" "subnet" {
  for_each                 = local.subnets
  name                     = each.value.subnet_name
  project                  = each.value.project_id
  region                   = each.value.region
  network                  = google_compute_network.vpc[each.value.network_name].id
  ip_cidr_range            = each.value.ip_cidr_range
  private_ip_google_access = each.value.private_ip_google_access
  purpose                  = each.value.purpose
  role                     = each.value.role
}

# 3. Private Services Access (Alocação de IP)
resource "google_compute_global_address" "psa_range" {
  for_each      = local.psa_configs
  name          = "${each.value.network_name}-psa-range"
  project       = each.value.project_id
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  network       = google_compute_network.vpc[each.key].id
  address       = each.value.address
  prefix_length = each.value.prefix_length
  labels        = each.value.labels
}

# 4. Private Services Access (Conexão)
resource "google_service_networking_connection" "psa_connection" {
  for_each                = local.psa_configs
  network                 = google_compute_network.vpc[each.key].id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.psa_range[each.key].name]
}

# 5. Cloud Router
resource "google_compute_router" "router" {
  for_each = local.routers
  name     = each.value.router_name
  project  = each.value.project_id
  region   = each.value.region
  network  = google_compute_network.vpc[each.value.network_name].id
  bgp {
    asn = each.value.asn
  }
}

# 6. Cloud NAT
resource "google_compute_router_nat" "nat" {
  for_each                           = local.nats
  name                               = each.value.nat_name
  project                            = each.value.project_id
  router                             = google_compute_router.router["${each.value.network_name}-${each.value.router_name}"].name
  region                             = each.value.region
  source_subnetwork_ip_ranges_to_nat = each.value.source_subnetwork_ip_ranges_to_nat
  nat_ip_allocate_option             = "AUTO_ONLY"
}
