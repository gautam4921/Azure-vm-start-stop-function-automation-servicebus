variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "name_suffix" {
  type = string
}

variable "servicebus_namespace_name" {
  type = string
}

variable "subscription_id" {
  type = string
}

variable "target_vm_resource_group" {
  type = string
}

variable "target_vm_names" {
  type = list(string)
}