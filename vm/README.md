# Test VM (Terraform + libvirt)

Throw-away Ubuntu 24.04 desktop VM, close to a laptop (GNOME, `fr_FR`, `fr` keyboard,
Europe/Paris, zsh), to validate the plugin on a clean system.

Requires Terraform ≥ 1.5, `mkisofs` and `xsltproc` on the host (apt: `genisoimage xsltproc`) (used by the libvirt provider), libvirt (`qemu:///system`, user in the `libvirt` group), an active
libvirt network and an existing storage pool (defaults: `default`, `images`).

```bash
terraform init
terraform plan
terraform apply      # ~10 min: image, cloud-init installs GNOME, then reboots into GDM
terraform output     # ip, ssh command, graphical console command
terraform destroy    # removes the VM and its volumes
```

Defaults (`variables.tf`): 4 GB RAM, 4 vCPU, 30 GB disk, user/password `tester`/`tester`
(throw-away, NAT only). Override with `-var` or a `terraform.tfvars` (git-ignored), e.g.
`-var image_source=/path/to/local.img` to skip the download, or
`-var desktop_package=ubuntu-desktop` for the full desktop.

## What the VM contains

cloud-init (`cloud-init/user-data.tftpl`) provisions a laptop-like environment:
GNOME, fr locale/keyboard, zsh, JetBrainsMono Nerd Font set in GNOME Terminal (needed by the catppuccin glyphs), **Ghostty** (snap, `files/ghostty.conf`, Catppuccin Mocha), a minimal `.zshrc` with the **starship** prompt (`files/starship.toml`, same as the laptop), and **the same tmux setup as the laptop minus the Jira part**:
`files/tmux.conf` → `~/.tmux.conf` (prefix `C-q`, vi mode, catppuccin theme, …), TPM cloned and its 8 plugins installed headless.
tmux-jira-views is declared as a TPM plugin (`alxcombo/tmux-jira-views`) and installed from GitHub at provisioning.

```bash
./push.sh --install    # dev loop: copy the local working tree over the TPM-installed plugin and reload tmux
```

A **fake Jira** (`../fake-jira`, systemd service on `localhost:8080`) is provisioned too, and `~/.config/tmux-jira-views/config` already points at it (token `fake-token`): the plugin keeps that config, so the popups show demo tickets right away.

Packages are upgraded at first boot (`upgrade_packages`, default `true`); set it to `false` for a faster but staler VM.

## Gotchas (already handled in the code)

- Ubuntu cloud images need **UEFI** (OVMF) and a **q35** machine.
- `disk { file = ... }` (needed so AppArmor allows the backing image) is declared `raw` by the provider:
  `disk-qcow2.xsl` forces `qcow2` and moves the cloud-init ISO to SATA.
- The provider writes an **empty network-config**, which disables DHCP: an explicit DHCP config is given in `main.tf`.
- cloud-init only runs once per disk: after changing `cloud-init/`, `terraform destroy && terraform apply`.
