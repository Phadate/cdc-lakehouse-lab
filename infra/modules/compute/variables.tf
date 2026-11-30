variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "subnet_id" {
  type = string
}

variable "subnet_prefix" {
  type        = string
  description = "CIDR of the VM subnet. The VM gets its 4th address (first usable in Azure), e.g. 10.20.1.4."
}

variable "vm_size" {
  type = string
}

variable "admin_username" {
  type = string
}

variable "ssh_public_key_path" {
  type = string
}

variable "ssh_public_keys" {
  type    = list(string)
  default = []
}

variable "postgres_db" {
  type    = string
  default = "sourcedb"
}

variable "postgres_user" {
  type    = string
  default = "cdc_admin"
}

# Pinned images. Check for newer tags before relying on these.
variable "repo_url" {
  type    = string
  default = "https://github.com/Phadate/cdc-lakehouse-lab.git"
}

variable "repo_ref" {
  type        = string
  description = "Branch or tag the VM clones to get docker/docker-compose.yml"
  default     = "main"
}

variable "auto_shutdown_time" {
  type    = string
  default = "2300"
}

variable "auto_shutdown_timezone" {
  type    = string
  default = "Central European Standard Time"
}

variable "tags" {
  type    = map(string)
  default = {}
}