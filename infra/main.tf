resource "proxmox_download_file" "release_20250806_debian_13_bookworm_qcow2_img_pve" {
  content_type       = "import"
  datastore_id       = "local"
  file_name          = "debian-13-generic-amd64-20250806-2196.qcow2"
  node_name          = "pve1"
  url                = "http://cloud.debian.org/images/cloud/trixie/20250806-2196/debian-13-generic-amd64-20250806-2196.qcow2"
  checksum           = "a7dfe434afc40afb0a791c777f3edba6b1a5c4b7315a61073fe5e34752d3bc5fd44ff67ef054eb4263687a97f7ce4896bf5bad5f216ef8b9d4a84541759e743d"
  checksum_algorithm = "sha512"
}

resource "proxmox_virtual_environment_vm" "vm_k8s_pve_001" {
  name        = "vm-k8s-pve-001"
  node_name   = "pve1"
  description = "Kubernetes nodes managed by terraform"

  cpu {
    cores = 2
  }

  memory {
    dedicated = 4096
  }

  boot_order = ["virtio0"]

  initialization {

    user_account {
      username = var.vm_username
      keys     = [trimspace(data.local_file.ssh_public_key.content)]
    }

    ip_config {
      ipv4 {
        address = var.vm_network_configs[0].addr
        gateway = var.vm_network_configs[0].gateway
      }
    }

  }

  disk {
    datastore_id = "local-lvm"
    import_from  = proxmox_download_file.release_20250806_debian_13_bookworm_qcow2_img_pve.id
    interface    = "virtio0"
    iothread     = true
    discard      = "on"
    size         = 30
  }

  network_device {
    bridge = "vmbr0"
  }
}

data "local_file" "ssh_public_key" {
  filename = var.public_key_location
}


resource "proxmox_virtual_environment_file" "user_data_cloud_config" {
  content_type = "snippets"
  datastore_id = "local"
  node_name    = "pve1"

  source_raw {
    data = <<-EOF
    #cloud-config
    hostname: test-ubuntu
    timezone: America/Guatemala
    users:
      - default
      - name: ${var.vm_username}
        groups:
          - sudo
        shell: /bin/bash
        ssh_authorized_keys:
          - ${trimspace(data.local_file.ssh_public_key.content)}
        sudo: ALL=(ALL) NOPASSWD:ALL
    package_update: true
    packages:
      - qemu-guest-agent
      - net-tools
      - curl
    runcmd:
      - systemctl enable qemu-guest-agent
      - systemctl start qemu-guest-agent
      - echo "done" > /tmp/cloud-config.done
    EOF

    file_name = "user-data-cloud-config.yaml"
  }
}
