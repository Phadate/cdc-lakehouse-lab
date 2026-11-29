variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "name_prefix" {
  type        = string
  description = "Lowercase letters/numbers only, max 16 chars. An 8-char hash is appended."
  default     = "stcdclake"

  validation {
    condition     = can(regex("^[a-z0-9]{3,16}$", var.name_prefix))
    error_message = "name_prefix must be 3-16 lowercase letters/numbers."
  }
}

variable "name_seed" {
  type        = string
  description = "Stable value hashed into the name (e.g. subscription ID + RG name). Same seed gives the same name."
}

variable "name_salt" {
  type        = string
  description = "Change this (e.g. v1 to v2) to force a new storage account name, for example after a name collision."
  default     = "v1"
}

variable "containers" {
  type        = list(string)
  description = "ADLS containers (file systems) to create"
  default     = ["staging","bronze", "silver", "gold", "checkpoints"]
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
