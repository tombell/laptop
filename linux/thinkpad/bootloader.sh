#!/usr/bin/env bash
set -euo pipefail

write_machine_limine_config() {
  local luks_uuid=$1

  write_limine_kernel_cmdline "$luks_uuid" "modprobe.blacklist=sp5100_tco" | write_limine_defaults
}

configure_boot_modules() {
  write_systemd_mkinitcpio_config 10-thinkpad-encryption.conf <<'EOF'
MODULES=(amdgpu)
EOF
}
