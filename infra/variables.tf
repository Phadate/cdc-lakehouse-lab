variable "subscription_id" {
  type = string
}

variable "location" {
  type    = string
  default = "polandcentral"
}

variable "resource_group_name" {
  type    = string
  default = "rg-cdc-lakehouse-poland"
}

# Network variables
variable "allowed_ssh_cidr" {
  description = "CIDR block allowed to SSH to the VM (your public IP/32)"
  type        = string
  default     = "37.31.48.80"
}

variable "vm_size" {
  description = "Azure VM SKU for running Docker (DB + Kafka + Kafka Connect)"
  type        = string
  default     = "Standard_B2ms"
}

variable "admin_username" {
  description = "Admin username for the Linux VM"
  type        = string
  default     = "kafkawarrior"
}

variable "ssh_public_key_path" {
  description = "Path to SSH public key file"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

variable "workspace_suffix" {
  description = "Short unique lowercase suffix for globally/regionally unique naming"
  type        = string
}

variable "storage_name_salt" {
  type        = string
  description = "Bump to get a new storage account name (e.g. on name collision)."
  default     = "v1"
}
