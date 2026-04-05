###############################################################
# Networking Module — Variables
###############################################################

variable "project_id"   { type = string }
variable "region"       { type = string }
variable "network_name" { type = string }
variable "environment"  { type = string }

variable "public_subnet_cidr"                 { type = string }
variable "private_subnet_cidr"                { type = string }
variable "private_subnet_secondary_pod_cidr"  { type = string }
variable "private_subnet_secondary_svc_cidr"  { type = string }

variable "ssh_source_ranges" {
  type    = list(string)
  default = ["0.0.0.0/0"]
}
