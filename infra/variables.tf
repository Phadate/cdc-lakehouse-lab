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

variable "storage_name_salt" {
  type        = string
  description = "Bump to get a new storage account name (e.g. on name collision)."
  default     = "v1"
}