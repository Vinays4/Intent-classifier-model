###############################################################
# MLOps GCP Infrastructure - Root Configuration
###############################################################

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }

  # Uncomment to use GCS backend for remote state
  # backend "gcs" {
  #   bucket = "your-tfstate-bucket"
  #   prefix = "mlops/terraform/state"
  # }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

# ── Networking ────────────────────────────────────────────────
module "networking" {
  source = "./modules/networking"

  project_id   = var.project_id
  region       = var.region
  network_name = var.network_name
  environment  = var.environment

  public_subnet_cidr                = var.public_subnet_cidr
  private_subnet_cidr               = var.private_subnet_cidr
  private_subnet_secondary_pod_cidr = var.private_subnet_secondary_pod_cidr
  private_subnet_secondary_svc_cidr = var.private_subnet_secondary_svc_cidr
}

# ── Compute ───────────────────────────────────────────────────
module "compute" {
  source = "./modules/compute"

  project_id  = var.project_id
  region      = var.region
  zone        = var.zone
  environment = var.environment

  network            = module.networking.network_self_link
  subnetwork         = module.networking.private_subnet_self_link
  bastion_subnetwork = module.networking.public_subnet_self_link

  ml_training_machine_type       = var.ml_training_machine_type
  ml_inference_machine_type      = var.ml_inference_machine_type
  bastion_machine_type           = var.bastion_machine_type
  intent_classifier_machine_type = var.intent_classifier_machine_type

  # Path to userdata.sh — relative to where you run terraform apply
  userdata_script_path = var.userdata_script_path

  ssh_source_ranges = var.ssh_source_ranges
}
