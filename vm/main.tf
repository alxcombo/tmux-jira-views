locals {
  ssh_key = trimspace(file(pathexpand(var.ssh_public_key_file)))
}

resource "libvirt_volume" "base" {
  name   = "${var.name}-base.qcow2"
  pool   = var.pool
  source = var.image_source
  format = "qcow2"
}

resource "libvirt_volume" "disk" {
  name           = "${var.name}.qcow2"
  pool           = var.pool
  base_volume_id = libvirt_volume.base.id
  size           = var.disk_size_gb * 1024 * 1024 * 1024
  format         = "qcow2"
}

resource "libvirt_cloudinit_disk" "init" {
  name = "${var.name}-init.iso"
  pool = var.pool
  user_data = templatefile("${path.module}/cloud-init/user-data.tftpl", {
    name                  = var.name
    user                  = var.user
    password              = var.password
    ssh_key               = local.ssh_key
    desktop_package       = var.desktop_package
    locale                = var.locale
    timezone              = var.timezone
    keyboard_layout       = var.keyboard_layout
    nerd_font_archive     = var.nerd_font_archive
    nerd_font_family      = var.nerd_font_family
    nerd_font_size        = var.nerd_font_size
    starship_version      = var.starship_version
    starship_toml_b64     = base64encode(file("${path.module}/files/starship.toml"))
    zshrc_b64             = base64encode(file("${path.module}/files/zshrc"))
    ghostty_conf_b64      = base64encode(file("${path.module}/files/ghostty.conf"))
    ghostty_snap_channel  = var.ghostty_snap_channel
    upgrade_packages      = var.upgrade_packages
    fake_jira_server_b64  = base64encode(file("${path.module}/../fake-jira/server.py"))
    fake_jira_tickets_b64 = base64encode(file("${path.module}/../fake-jira/tickets.json"))
    tmux_jira_config_b64  = base64encode(file("${path.module}/files/tmux-jira-views.config"))
    tmux_conf_b64         = base64encode(replace(file("${path.module}/files/tmux.conf"), "__HOME__", "/home/${var.user}"))
    tmux_new_session_b64  = base64encode(file("${path.module}/files/tmux-new-session.sh"))
  })
  # An empty network-config makes cloud-init disable DHCP
  network_config = yamlencode({
    version = 2
    ethernets = {
      nic = { match = { name = "en*" }, dhcp4 = true }
    }
  })
  meta_data = "instance-id: ${var.name}\nlocal-hostname: ${var.name}\n"
}

resource "libvirt_domain" "vm" {
  name   = var.name
  memory = var.memory_mb
  vcpu   = var.vcpus

  machine = "q35"

  # Ubuntu cloud images need UEFI (SeaBIOS: "No bootable device")
  firmware = "/usr/share/OVMF/OVMF_CODE_4M.fd"
  nvram {
    file     = "/var/lib/libvirt/qemu/nvram/${var.name}_VARS.fd"
    template = "/usr/share/OVMF/OVMF_VARS_4M.fd"
  }

  cloudinit  = libvirt_cloudinit_disk.init.id
  qemu_agent = true

  cpu {
    mode = "host-passthrough"
  }

  # `file` (not volume_id): AppArmor then also allows the backing image
  disk {
    file = libvirt_volume.disk.id
  }

  network_interface {
    network_name   = var.network
    wait_for_lease = true
  }

  graphics {
    type        = "spice"
    listen_type = "address"
    autoport    = true
  }

  video {
    type = "virtio"
  }

  # The provider reads `file` back as volume_id: avoid a perpetual diff
  lifecycle {
    ignore_changes = [disk]
  }

  xml {
    xslt = file("${path.module}/disk-qcow2.xsl")
  }

  console {
    type        = "pty"
    target_type = "serial"
    target_port = "0"
  }
}
