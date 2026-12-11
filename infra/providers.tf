terraform {
  required_version = ">=1.17.3"
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.125.1"
    }
    local = {
      source  = "hashicorp/local"
      version = "2.9.1"
    }
  }
}


provider "proxmox" {
  endpoint = "https://192.168.1.22:8006"
  username = var.pm_username
  password = var.pm_password
  insecure = true
}

provider "local" {
}
