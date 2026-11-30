variable "subscription_id" {
  type = string
}

variable "location" {
  type    = string
  default = "germanywestcentral"
}

variable "resource_group_name" {
  type    = string
  default = "rg-cdc-lakehouse-poland"
}

# Network variables
variable "allowed_ssh_cidr" {
  description = "CIDR block allowed to SSH to the VM (your public IP/32)"
  type        = list(string)
  default     = ["37.31.48.80/32"]

  validation {
    condition = (
      length(var.allowed_ssh_cidr) > 0 &&
      alltrue([
        for cidr in var.allowed_ssh_cidr :
        can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}/32$", cidr)) &&
        can(cidrhost(cidr, 0))
      ])
    )
    error_message = "allowed_ssh_cidr must be a valid IPv4 /32 CIDR, for example 37.00.00.00/32."
  }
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
  default     = "v1"
}

variable "ssh_public_keys" {
  description = "List of SSH public key strings (e.g., ssh-ed25519 AAAA...) for authorized users"
  type        = list(string)
  default     = []
}