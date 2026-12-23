output "ip" {
  value = try(libvirt_domain.vm.network_interface[0].addresses[0], null)
}

output "ssh" {
  value = "ssh ${var.user}@${try(libvirt_domain.vm.network_interface[0].addresses[0], "<ip>")}"
}

output "graphical_console" {
  value = "virt-manager --connect qemu:///system --show-domain-console ${var.name}   (login: ${var.user} / ${var.password})"
}

output "user" {
  value = var.user
}
