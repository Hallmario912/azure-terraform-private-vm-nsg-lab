variable "subscription_id" {
  description = "Azure subscription used for this lab."
  type        = string
  default     = null
}

variable "location" {
  description = "Azure region for Project 19 resources."
  type        = string
  default     = "eastus2"
}

variable "resource_group_name" {
  description = "Name of the resource group for Project 19."
  type        = string
  default     = "rg-p19-terraform"
}

variable "vm_size" {
  description = "Azure VM SKU."
  type        = string
  default     = "Standard_D2as_v6"
}

variable "admin_username" {
  description = "Linux administrator account name."
  type        = string
  default     = "azureuser"
}

variable "admin_ssh_public_key_path" {
  description = "Path to the SSH public key used for VM administration."
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}

variable "os_disk_size_gb" {
  description = "Provisioned size of the Standard SSD LRS OS disk."
  type        = number
  default     = 32

  validation {
    condition     = var.os_disk_size_gb >= 32
    error_message = "The OS disk must be at least 32 GiB for this configuration."
  }
}

variable "vnet_address_space" {
  description = "Address space for the Project 19 virtual network."
  type        = list(string)
  default     = ["10.19.0.0/16"]
}

variable "subnet_address_prefixes" {
  description = "Address prefixes for the VM subnet."
  type        = list(string)
  default     = ["10.19.1.0/24"]
}
