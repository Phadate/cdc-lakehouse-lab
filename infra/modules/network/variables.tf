variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "allowed_ssh_cidr" {
  type = list(string)
}
