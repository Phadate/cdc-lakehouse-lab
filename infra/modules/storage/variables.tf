variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "name_prefix" {
  type        = string
  description = "Lowercase letters/numbers only, max 16 chars. A fixed 6-character hash is appended."
  default     = "stcdclake"

  validation {
    condition     = can(regex("^[a-z0-9]{3,16}$", var.name_prefix))
    error_message = "name_prefix must be 3-16 lowercase letters/numbers."
  }
}

variable "seed" {
  type        = string
  description = "Fixed seed used to derive the deterministic storage account suffix"
  default     = "cdc-lakehouse-lab-v1"
}

variable "containers" {
  type        = list(string)
  description = "ADLS containers (file systems) to create"
  default     = ["staging", "bronze", "silver", "gold", "checkpoints"]
}

variable "blob_data_contributor_principal_ids" {
  type        = map(string)
  description = "Optional. Map of label => principal ID to grant Storage Blob Data Contributor (e.g. the Databricks access connector later)."
  default     = {}
}

variable "tags" {
  type    = map(string)
  default = {}
}
