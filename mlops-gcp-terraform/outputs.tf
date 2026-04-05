###############################################################
# Root Outputs
###############################################################

output "vpc_network_name" {
  description = "VPC network name"
  value       = module.networking.network_name
}

output "vpc_network_self_link" {
  description = "VPC network self-link"
  value       = module.networking.network_self_link
}

output "public_subnet_self_link" {
  description = "Public subnet self-link"
  value       = module.networking.public_subnet_self_link
}

output "private_subnet_self_link" {
  description = "Private subnet self-link"
  value       = module.networking.private_subnet_self_link
}

output "cloud_nat_name" {
  description = "Cloud NAT gateway name (= AWS Internet Gateway for private egress)"
  value       = module.networking.cloud_nat_name
}

output "bastion_public_ip" {
  description = "External IP of the bastion host"
  value       = module.compute.bastion_public_ip
}

# ML Training VM output — disabled until training VM is enabled
# output "ml_training_vm_internal_ip" {
#   description = "Internal IP of the ML training VM"
#   value       = module.compute.ml_training_vm_internal_ip
# }

output "ml_inference_vm_internal_ip" {
  description = "Internal IP of the ML inference VM"
  value       = module.compute.ml_inference_vm_internal_ip
}

output "intent_classifier_public_ip" {
  description = "External IP of the intent classifier VM"
  value       = module.compute.intent_classifier_public_ip
}

output "intent_classifier_vm_name" {
  description = "VM name for SSH access"
  value       = module.compute.intent_classifier_vm_name
}
