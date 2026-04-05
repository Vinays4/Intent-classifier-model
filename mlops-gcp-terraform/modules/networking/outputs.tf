###############################################################
# Networking Module — Outputs
###############################################################

output "network_name"      { value = google_compute_network.mlops_vpc.name }
output "network_self_link" { value = google_compute_network.mlops_vpc.self_link }
output "network_id"        { value = google_compute_network.mlops_vpc.id }

output "public_subnet_self_link"  { value = google_compute_subnetwork.public.self_link }
output "public_subnet_name"       { value = google_compute_subnetwork.public.name }

output "private_subnet_self_link" { value = google_compute_subnetwork.private.self_link }
output "private_subnet_name"      { value = google_compute_subnetwork.private.name }

output "cloud_nat_name"           { value = google_compute_router_nat.nat.name }
output "cloud_router_name"        { value = google_compute_router.router.name }
