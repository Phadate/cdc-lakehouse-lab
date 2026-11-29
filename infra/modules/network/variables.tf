variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "name_prefix" {
  type        = string
  description = "Used in resource names, e.g. cdc-lab gives vnet-cdc-lab"
  default     = "cdc-lab"
}

variable "address_space" {
  type    = list(string)
  default = ["10.20.0.0/16"]
}

variable "vm_subnet_prefix" {
  type    = string
  default = "10.20.1.0/24"
}

variable "ssh_source_cidr" {
  type        = string
  description = "Public IP in /32 form allowed to SSH to the VM subnet. Null means no SSH rule."
  default     = null

  validation {
    condition     = var.ssh_source_cidr == null || can(cidrnetmask(var.ssh_source_cidr))
    error_message = "ssh_source_cidr must be CIDR notation, e.g. 203.0.113.10/32."
  }
}

variable "enable_databricks_subnets" {
  type        = bool
  description = "Create the two delegated subnets for Databricks VNet injection."
  default     = false
}

variable "databricks_host_prefix" {
  type    = string
  default = "10.20.2.0/26"
}

variable "databricks_container_prefix" {
  type    = string
  default = "10.20.2.64/26"
}

variable "tags" {
  type    = map(string)
  default = {}
}
