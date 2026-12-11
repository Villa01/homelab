variable "pm_username" {
  type        = string
  description = "Proxmox username"
}

variable "pm_password" {
  type        = string
  description = "Proxmox password"
}


variable "public_key_location" {
  type        = string
  description = "Global path to public key including the file name"
}

variable "vm_username" {
  type        = string
  description = "Root level user created with each vm, sudo access enabled"
  default     = "root"
}

variable "vm_network_configs" {
  type = list(object({
    addr    = string
    gateway = string
  }))
}
