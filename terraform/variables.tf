variable "subscription_id" {
  type        = string
  description = "Azure subscription ID"
}

variable "location" {
  type    = string
  default = "South India"
}

variable "resource_group_name" {
  type    = string
  default = "rg-vm-sb-lab"
}

variable "vm_name" {
  type    = string
  default = "vm-sb-lab-01"
}

variable "vm_size" {
  type    = string
  default = "Standard_B2s"
}

variable "admin_username" {
  type    = string
  default = "azureadmin"
}

variable "ssh_public_key" {
  type        = string
  description = "Public SSH key for Linux VM"
}

variable "pipeline_service_principal_object_id" {
  type        = string
  description = "Object ID of Azure DevOps service connection identity"
  default     = null
}