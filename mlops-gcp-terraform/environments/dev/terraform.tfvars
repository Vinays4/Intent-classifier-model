###############################################################
# environments/dev/terraform.tfvars
# Copy to repo root or pass with: terraform apply -var-file=environments/dev/terraform.tfvars
###############################################################

project_id  = "project-fe9b55e8-d9bb-4671-98b"   # <-- replace
region      = "us-east1"
zone        = "us-east1-b"
environment = "dev"

network_name = "mlops-vpc"

# Subnets
public_subnet_cidr                 = "10.0.1.0/24"
private_subnet_cidr                = "10.0.2.0/24"
private_subnet_secondary_pod_cidr  = "10.1.0.0/16"
private_subnet_secondary_svc_cidr  = "10.2.0.0/20"

# VM sizes (cost-optimised for dev)
bastion_machine_type       = "e2-micro"
ml_training_machine_type   = "e2-micro"    # upgrade to a2-highgpu-1g for GPU
ml_inference_machine_type  = "e2-micro"

# Restrict to your IP in production
ssh_source_ranges = ["0.0.0.0/0"]

# Intent Classifier VM
intent_classifier_machine_type = "e2-medium"

# Path to userdata.sh — place userdata.sh in the same folder as main.tf
userdata_script_path = "userdata.sh"
