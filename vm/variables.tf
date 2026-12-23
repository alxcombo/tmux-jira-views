variable "libvirt_uri" {
  type    = string
  default = "qemu:///system"
}

variable "name" {
  type    = string
  default = "tmux-jira-views-test"
}

variable "memory_mb" {
  type    = number
  default = 4096
}

variable "vcpus" {
  type    = number
  default = 4
}

variable "disk_size_gb" {
  type    = number
  default = 30
}

variable "pool" {
  description = "Existing libvirt storage pool"
  type        = string
  default     = "images"
}

variable "network" {
  description = "Existing, active libvirt network"
  type        = string
  default     = "default"
}

variable "image_source" {
  description = "Ubuntu cloud image: URL or local path"
  type        = string
  default     = "https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
}

variable "user" {
  type    = string
  default = "tester"
}

variable "password" {
  description = "Console/GDM login password (throw-away VM, NAT only)"
  type        = string
  default     = "tester"
}

variable "ssh_public_key_file" {
  type    = string
  default = "~/.ssh/id_rsa.pub"
}

variable "desktop_package" {
  description = "ubuntu-desktop-minimal (light) or ubuntu-desktop (like a laptop)"
  type        = string
  default     = "ubuntu-desktop-minimal"
}

variable "locale" {
  type    = string
  default = "fr_FR.UTF-8"
}

variable "keyboard_layout" {
  type    = string
  default = "fr"
}

variable "timezone" {
  type    = string
  default = "Europe/Paris"
}

variable "nerd_font_archive" {
  description = "Nerd Fonts release archive name (github.com/ryanoasis/nerd-fonts/releases)"
  type        = string
  default     = "JetBrainsMono"
}

variable "nerd_font_family" {
  description = "Font family set in GNOME Terminal"
  type        = string
  default     = "JetBrainsMono Nerd Font"
}

variable "nerd_font_size" {
  type    = number
  default = 12
}

variable "starship_version" {
  type    = string
  default = "1.27.0"
}

variable "ghostty_snap_channel" {
  type    = string
  default = "latest/stable"
}

variable "upgrade_packages" {
  description = "apt full-upgrade at first boot (slower, but avoids a manual update afterwards)"
  type        = bool
  default     = true
}
