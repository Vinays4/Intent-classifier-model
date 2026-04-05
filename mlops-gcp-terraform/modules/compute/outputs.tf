###############################################################
# Compute Module — Outputs
###############################################################

output "bastion_public_ip" {
  value = google_compute_address.bastion_ip.address
}

# ML Training VM output — disabled until training VM is enabled
# output "ml_training_vm_internal_ip" {
#   value = google_compute_instance.ml_training.network_interface[0].network_ip
# }

output "ml_inference_vm_internal_ip" {
  value = google_compute_instance.ml_inference.network_interface[0].network_ip
}

output "ml_vm_service_account_email" {
  value = google_service_account.ml_vm_sa.email
}

output "intent_classifier_public_ip" {
  description = "External IP of the intent classifier VM — use this to call /predict"
  value       = google_compute_address.intent_classifier_ip.address
}

output "intent_classifier_vm_name" {
  description = "VM name — use with: gcloud compute ssh <name> --zone=<zone>"
  value       = google_compute_instance.intent_classifier.name
}
