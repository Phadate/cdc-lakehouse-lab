variable "resource_group_name" {
  type = string
}

variable "location" {
  type    = string
  default = "westeurope"
}

variable "workspace_suffix" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
