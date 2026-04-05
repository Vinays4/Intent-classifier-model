###############################################################
# Networking Module
# AWS Equivalent:
#   google_compute_network          -> aws_vpc
#   google_compute_subnetwork       -> aws_subnet
#   google_compute_router           -> (part of) aws_internet_gateway
#   google_compute_router_nat       -> aws_nat_gateway / aws_internet_gateway
#   google_compute_route            -> aws_route / aws_route_table
#   google_compute_firewall         -> aws_security_group
###############################################################

# ── VPC Network (≈ aws_vpc) ───────────────────────────────────
resource "google_compute_network" "mlops_vpc" {
  name                    = "${var.network_name}-${var.environment}"
  auto_create_subnetworks = false   # custom mode — full control like AWS VPC
  routing_mode            = "REGIONAL"
  description             = "MLOps VPC for ${var.environment} environment"
}

# ── Public Subnet (≈ aws_subnet with map_public_ip_on_launch) ─
resource "google_compute_subnetwork" "public" {
  name          = "${var.network_name}-public-${var.environment}"
  ip_cidr_range = var.public_subnet_cidr
  region        = var.region
  network       = google_compute_network.mlops_vpc.id

  # Flow logs for auditability
  log_config {
    aggregation_interval = "INTERVAL_5_SEC"
    flow_sampling        = 0.5
    metadata             = "INCLUDE_ALL_METADATA"
  }
}

# ── Private Subnet (≈ aws_subnet without public IP) ───────────
resource "google_compute_subnetwork" "private" {
  name                     = "${var.network_name}-private-${var.environment}"
  ip_cidr_range            = var.private_subnet_cidr
  region                   = var.region
  network                  = google_compute_network.mlops_vpc.id
  private_ip_google_access = true   # access GCP APIs without public IP

  # Secondary ranges (needed for GKE; harmless otherwise)
  secondary_ip_range {
    range_name    = "gke-pods"
    ip_cidr_range = var.private_subnet_secondary_pod_cidr
  }
  secondary_ip_range {
    range_name    = "gke-services"
    ip_cidr_range = var.private_subnet_secondary_svc_cidr
  }

  log_config {
    aggregation_interval = "INTERVAL_5_SEC"
    flow_sampling        = 0.5
    metadata             = "INCLUDE_ALL_METADATA"
  }
}

# ── Cloud Router (≈ AWS route table backbone) ─────────────────
resource "google_compute_router" "router" {
  name    = "${var.network_name}-router-${var.environment}"
  region  = var.region
  network = google_compute_network.mlops_vpc.id

  bgp {
    asn = 64514
  }
}

# ── Cloud NAT (≈ aws_internet_gateway + aws_nat_gateway) ──────
# Gives private-subnet VMs outbound internet access (pip install, apt-get, etc.)
resource "google_compute_router_nat" "nat" {
  name                               = "${var.network_name}-nat-${var.environment}"
  router                             = google_compute_router.router.name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"

  subnetwork {
    name                    = google_compute_subnetwork.private.id
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
  }

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}

# ── Default Route to Internet (≈ aws_route 0.0.0.0/0 -> igw) ─
# GCP automatically creates a default route for the public subnet;
# this explicit route ensures custom network keeps it.
resource "google_compute_route" "internet_egress" {
  name             = "${var.network_name}-internet-route-${var.environment}"
  network          = google_compute_network.mlops_vpc.id
  dest_range       = "0.0.0.0/0"
  priority         = 1000
  next_hop_gateway = "global/gateways/default-internet-gateway"

  # Only applies to public subnet instances (tagged "public")
  tags = ["public"]
}

# ── Firewall Rules (≈ aws_security_group) ─────────────────────

# Allow SSH to bastion from allowed source ranges
resource "google_compute_firewall" "allow_ssh_bastion" {
  name    = "${var.network_name}-allow-ssh-bastion-${var.environment}"
  network = google_compute_network.mlops_vpc.id

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = var.ssh_source_ranges
  target_tags   = ["bastion"]
  description   = "Allow SSH to bastion host"
}

# Allow internal traffic within VPC (≈ aws_security_group all internal)
resource "google_compute_firewall" "allow_internal" {
  name    = "${var.network_name}-allow-internal-${var.environment}"
  network = google_compute_network.mlops_vpc.id

  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }
  allow {
    protocol = "udp"
    ports    = ["0-65535"]
  }
  allow {
    protocol = "icmp"
  }

  source_ranges = [
    var.public_subnet_cidr,
    var.private_subnet_cidr,
  ]
  description = "Allow all internal VPC traffic"
}

# Allow ML API port (e.g. FastAPI / TensorFlow Serving on 8080)
resource "google_compute_firewall" "allow_ml_api" {
  name    = "${var.network_name}-allow-ml-api-${var.environment}"
  network = google_compute_network.mlops_vpc.id

  allow {
    protocol = "tcp"
    ports    = ["8080", "8501", "5000", "6006"]  # TF Serving, FastAPI, MLflow, TensorBoard
  }

  source_ranges = [var.public_subnet_cidr]
  target_tags   = ["ml-inference"]
  description   = "Allow ML API access from public subnet"
}

# Allow health checks from GCP load balancer probes
resource "google_compute_firewall" "allow_health_checks" {
  name    = "${var.network_name}-allow-health-checks-${var.environment}"
  network = google_compute_network.mlops_vpc.id

  allow {
    protocol = "tcp"
  }

  # GCP health check probe ranges
  source_ranges = ["130.211.0.0/22", "35.191.0.0/16"]
  target_tags   = ["ml-inference"]
  description   = "Allow GCP load balancer health checks"
}

# Allow HTTP port 80 to intent classifier VM (nginx)
resource "google_compute_firewall" "allow_http_intent_classifier" {
  name    = "${var.network_name}-allow-http-intent-classifier-${var.environment}"
  network = google_compute_network.mlops_vpc.id

  allow {
    protocol = "tcp"
    ports    = ["80", "443"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["intent-classifier"]
  description   = "Allow HTTP/HTTPS to intent classifier nginx"
}
