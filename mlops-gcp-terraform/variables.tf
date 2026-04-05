###############################################################
# Root Variables
###############################################################

variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP region (e.g. us-central1)"
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "GCP zone for compute resources"
  type        = string
  default     = "us-central1-a"
}

variable "environment" {
  description = "Deployment environment (dev | staging | prod)"
  type        = string
  default     = "dev"
}

variable "network_name" {
  description = "Name of the VPC network"
  type        = string
  default     = "mlops-vpc"
}

# ── Subnet CIDRs ──────────────────────────────────────────────

variable "public_subnet_cidr" {
  description = "CIDR for the public subnet (bastion / ingress)"
  type        = string
  default     = "10.0.1.0/24"
}

variable "private_subnet_cidr" {
  description = "Primary CIDR for the private ML workload subnet"
  type        = string
  default     = "10.0.2.0/24"
}

variable "private_subnet_secondary_pod_cidr" {
  description = "Secondary range for GKE pods (if using GKE)"
  type        = string
  default     = "10.1.0.0/16"
}

variable "private_subnet_secondary_svc_cidr" {
  description = "Secondary range for GKE services (if using GKE)"
  type        = string
  default     = "10.2.0.0/20"
}

# ── Machine types ─────────────────────────────────────────────

variable "ml_training_machine_type" {
  description = "Machine type for ML training VM (GPU node)"
  type        = string
  default     = "n1-standard-8"   # swap for a2-highgpu-1g for A100
}

variable "ml_inference_machine_type" {
  description = "Machine type for ML inference / serving VM"
  type        = string
  default     = "n1-standard-4"
}

variable "bastion_machine_type" {
  description = "Machine type for the bastion host"
  type        = string
  default     = "e2-micro"
}

variable "ssh_source_ranges" {
  description = "CIDR blocks allowed to SSH into the bastion"
  type        = list(string)
  default     = ["0.0.0.0/0"]   # restrict to your IP in production!
}

variable "intent_classifier_machine_type" {
  description = "Machine type for the intent classifier VM"
  type        = string
  default     = "e2-standard-2"
}

variable "userdata_script_path" {
  description = "Path to userdata.sh — relative to the Terraform root (where you run terraform apply)"
  type        = string
  default     = "userdata.sh"
}
