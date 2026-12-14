#!/usr/bin/env bash
set -euo pipefail

write_machine_limine_config() {
  local luks_uuid=$1

  write_limine_kernel_cmdline "$luks_uuid" "intel_iommu=on iommu=pt pm_async=off" | write_limine_defaults
}

configure_boot_modules() {
  write_systemd_mkinitcpio_config 10-t2-encryption.conf <<'EOF'
MODULES=(t2bce_dma t2bce_core t2bce_vhci usbhid hid_apple)
EOF
  sudo install -d /etc/modules-load.d
  echo t2bce_vhci | sudo tee /etc/modules-load.d/t2.conf >/dev/null
}
