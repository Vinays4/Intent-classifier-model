###############################################################
# Compute Module
# AWS Equivalent:
#   google_compute_instance       -> aws_instance (EC2)
#   google_service_account        -> aws_iam_role / instance profile
#   google_compute_address        -> aws_eip (Elastic IP)
###############################################################

# ── Intent Classifier VM (runs userdata.sh on boot) ───────────
# This VM provisions the full intent classifier stack:
#   nginx + gunicorn + Flask app via userdata.sh startup script

resource "google_compute_address" "intent_classifier_ip" {
  name   = "intent-classifier-ip-${var.environment}"
  region = var.region
}

resource "google_compute_instance" "intent_classifier" {
  name         = "intent-classifier-vm-${var.environment}"
  machine_type = var.intent_classifier_machine_type
  zone         = var.zone

  tags = ["intent-classifier", "http-server", "public"]

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"   # Ubuntu 22.04 — matches your tested setup
      size  = 30
      type  = "pd-standard"
    }
  }

  network_interface {
    network    = var.network
    subnetwork = var.bastion_subnetwork   # public subnet — needs external IP for nginx

    # Static external IP
    access_config {
      nat_ip = google_compute_address.intent_classifier_ip.address
    }
  }

  # ── Startup script = your userdata.sh ─────────────────────
  # file() reads userdata.sh from the same directory as your
  # root main.tf when you run terraform apply
  metadata_startup_script = file(var.userdata_script_path)

  metadata = {
    enable-oslogin = "TRUE"
  }

  service_account {
    email  = google_service_account.ml_vm_sa.email
    scopes = ["cloud-platform"]
  }

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  labels = {
    environment = var.environment
    role        = "intent-classifier"
    managed-by  = "terraform"
  }
}

# ── Service Account for ML VMs (≈ EC2 IAM Instance Profile) ──
resource "google_service_account" "ml_vm_sa" {
  account_id   = "mlops-vm-sa-${var.environment}"
  display_name = "MLOps VM Service Account (${var.environment})"
}

# Grant SA access to GCS (model artifacts), Artifact Registry, Vertex AI
resource "google_project_iam_member" "sa_storage" {
  project = var.project_id
  role    = "roles/storage.objectAdmin"
  member  = "serviceAccount:${google_service_account.ml_vm_sa.email}"
}

resource "google_project_iam_member" "sa_artifact_registry" {
  project = var.project_id
  role    = "roles/artifactregistry.reader"
  member  = "serviceAccount:${google_service_account.ml_vm_sa.email}"
}

resource "google_project_iam_member" "sa_logging" {
  project = var.project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${google_service_account.ml_vm_sa.email}"
}

resource "google_project_iam_member" "sa_monitoring" {
  project = var.project_id
  role    = "roles/monitoring.metricWriter"
  member  = "serviceAccount:${google_service_account.ml_vm_sa.email}"
}

# ── Bastion Host (≈ EC2 in public subnet) ─────────────────────
resource "google_compute_address" "bastion_ip" {
  name   = "mlops-bastion-ip-${var.environment}"
  region = var.region
}

resource "google_compute_instance" "bastion" {
  name         = "mlops-bastion-${var.environment}"
  machine_type = var.bastion_machine_type
  zone         = var.zone

  tags = ["bastion", "public"]   # matches firewall target_tags

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
      size  = 20
      type  = "pd-standard"
    }
  }

  network_interface {
    network    = var.network
    subnetwork = var.bastion_subnetwork

    # Attach static external IP (≈ aws_eip)
    access_config {
      nat_ip = google_compute_address.bastion_ip.address
    }
  }

  metadata = {
    enable-oslogin = "TRUE"   # OS Login replaces SSH key management
  }

  metadata_startup_script = <<-EOF
    #!/bin/bash
    apt-get update -y
    apt-get install -y \
      curl wget git unzip \
      python3-pip python3-venv \
      tmux htop
    # Install gcloud SDK components
    apt-get install -y google-cloud-sdk
  EOF

  service_account {
    email  = google_service_account.ml_vm_sa.email
    scopes = ["cloud-platform"]
  }

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  labels = {
    environment = var.environment
    role        = "bastion"
    managed-by  = "terraform"
  }
}

# ── ML Training VM — DISABLED (uncomment when ready to train) ─
# To enable: remove the /* and */ markers below
/*
resource "google_compute_instance" "ml_training" {
  name         = "mlops-training-${var.environment}"
  machine_type = var.ml_training_machine_type
  zone         = var.zone

  tags = ["ml-training"]

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
      size  = 200
      type  = "pd-standard"
    }
  }

  attached_disk {
    source      = google_compute_disk.training_data.self_link
    device_name = "training-data"
    mode        = "READ_WRITE"
  }

  network_interface {
    network    = var.network
    subnetwork = var.subnetwork
  }

  metadata = {
    enable-oslogin = "TRUE"
  }

  metadata_startup_script = <<-SCRIPT
    #!/bin/bash
    set -e
    pip3 install --upgrade pip
    pip3 install mlflow wandb dvc[gcs] torch torchvision scikit-learn pandas numpy google-cloud-storage google-cloud-aiplatform
    mkdir -p /mnt/training-data
    mount -o discard,defaults /dev/disk/by-id/google-training-data /mnt/training-data || true
  SCRIPT

  service_account {
    email  = google_service_account.ml_vm_sa.email
    scopes = ["cloud-platform"]
  }

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  labels = {
    environment = var.environment
    role        = "ml-training"
    managed-by  = "terraform"
  }
}
*/

# Training data disk — DISABLED (uncomment with ml_training VM above)
/*
resource "google_compute_disk" "training_data" {
  name  = "mlops-training-data-${var.environment}"
  type  = "pd-standard"
  zone  = var.zone
  size  = 100

  labels = {
    environment = var.environment
    managed-by  = "terraform"
  }
}
*/

# ── ML Inference / Serving VM (≈ EC2 in private subnet) ───────
resource "google_compute_instance" "ml_inference" {
  name         = "mlops-inference-${var.environment}"
  machine_type = var.ml_inference_machine_type
  zone         = var.zone

  tags = ["ml-inference"]

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
      size  = 50
      type  = "pd-standard"   # HDD - avoids SSD quota
    }
  }

  network_interface {
    network    = var.network
    subnetwork = var.subnetwork
    # No public IP — fronted by internal load balancer
  }

  metadata = {
    enable-oslogin = "TRUE"
  }

  metadata_startup_script = <<-EOF
    #!/bin/bash
    set -e
    pip3 install --upgrade pip
    pip3 install \
      mlflow \
      fastapi uvicorn \
      tensorflow-serving-api \
      google-cloud-storage \
      prometheus-client
    # Pull and start model server (customize for your framework)
    # docker run -d -p 8501:8501 tensorflow/serving
  EOF

  service_account {
    email  = google_service_account.ml_vm_sa.email
    scopes = ["cloud-platform"]
  }

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  labels = {
    environment = var.environment
    role        = "ml-inference"
    managed-by  = "terraform"
  }
}
