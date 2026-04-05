# MLOps GCP Terraform Infrastructure

## AWS → GCP Mapping

| AWS Resource | GCP Equivalent | Terraform Resource |
|---|---|---|
| VPC | VPC Network (custom mode) | `google_compute_network` |
| Subnet | Subnetwork | `google_compute_subnetwork` |
| Internet Gateway | Default Internet Gateway + Cloud Router | `google_compute_router` |
| NAT Gateway | Cloud NAT | `google_compute_router_nat` |
| Route Table | Routes | `google_compute_route` |
| Security Group | Firewall Rules | `google_compute_firewall` |
| EC2 Instance | Compute Engine VM | `google_compute_instance` |
| EBS Volume | Persistent Disk | `google_compute_disk` |
| Elastic IP | Regional Address | `google_compute_address` |
| IAM Instance Profile | Service Account | `google_service_account` |

---

## Project Structure

```
mlops-gcp-terraform/
├── main.tf                        # Root config, module wiring
├── variables.tf                   # All input variables
├── outputs.tf                     # Root outputs
├── environments/
│   └── dev/
│       └── terraform.tfvars       # Dev-specific values
└── modules/
    ├── networking/
    │   ├── main.tf                # VPC, subnets, NAT, routes, firewall
    │   ├── variables.tf
    │   └── outputs.tf
    └── compute/
        ├── main.tf                # Bastion, training VM, inference VM, disks, SA
        ├── variables.tf
        └── outputs.tf
```

---

## Prerequisites

### 1. Install Terraform

**macOS (Homebrew)**
```bash
brew tap hashicorp/tap
brew install hashicorp/tap/terraform
terraform -version
```

**Linux (Ubuntu/Debian)**
```bash
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install terraform
terraform -version
```

**Windows (Chocolatey)**
```powershell
choco install terraform
```

### 2. Install & Authenticate gcloud CLI

```bash
# Install (Linux)
curl https://sdk.cloud.google.com | bash
exec -l $SHELL

# Authenticate
gcloud auth login
gcloud auth application-default login

# Set project
gcloud config set project YOUR-GCP-PROJECT-ID
```

### 3. Enable Required GCP APIs

```bash
gcloud services enable \
  compute.googleapis.com \
  iam.googleapis.com \
  cloudresourcemanager.googleapis.com \
  logging.googleapis.com \
  monitoring.googleapis.com
```

---

## Deploy

```bash
# 1. Clone / enter the project directory
cd mlops-gcp-terraform

# 2. Edit the project ID
sed -i 's/YOUR-GCP-PROJECT-ID/my-actual-project/' environments/dev/terraform.tfvars

# 3. Initialise (downloads GCP provider)
terraform init

# 4. Preview changes
terraform plan -var-file=environments/dev/terraform.tfvars

# 5. Apply
terraform apply -var-file=environments/dev/terraform.tfvars

# 6. Show outputs (IPs, resource names)
terraform output
```

---

## SSH Access Pattern

```
Internet → Bastion (public IP, port 22) → ML VMs (private IPs)
```

```bash
# SSH to bastion
ssh -i ~/.ssh/id_rsa user@$(terraform output -raw bastion_public_ip)

# From bastion, reach training VM
ssh $(terraform output -raw ml_training_vm_internal_ip)
```

Or use IAP tunnel (no public key needed):
```bash
gcloud compute ssh mlops-bastion-dev --tunnel-through-iap
```

---

## Tear Down

```bash
terraform destroy -var-file=environments/dev/terraform.tfvars
```

---

## GPU Training (optional)

In `modules/compute/main.tf`, uncomment the `guest_accelerator` block and set:
```hcl
ml_training_machine_type = "a2-highgpu-1g"   # A100 40GB
# or
ml_training_machine_type = "n1-standard-8"    # with T4 accelerator
```
