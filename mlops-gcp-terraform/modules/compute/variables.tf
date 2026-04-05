###############################################################
# Compute Module — Variables
###############################################################

variable "project_id"  { type = string }
variable "region"      { type = string }
variable "zone"        { type = string }
variable "environment" { type = string }

variable "network"            { type = string }
variable "subnetwork"         { type = string }
variable "bastion_subnetwork" { type = string }

variable "ml_training_machine_type"  { type = string }
variable "ml_inference_machine_type" { type = string }
variable "bastion_machine_type"      { type = string }

variable "ssh_source_ranges" {
  type    = list(string)
  default = ["0.0.0.0/0"]
}

variable "intent_classifier_machine_type" {
  description = "Machine type for the intent classifier VM"
  type        = string
  default     = "e2-standard-2"
}

variable "userdata_script_path" {
  description = "Path to userdata.sh relative to the Terraform root directory"
  type        = string
  default     = "userdata.sh"
}
