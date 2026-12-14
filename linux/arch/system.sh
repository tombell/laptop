#!/usr/bin/env bash
set -euo pipefail

system_machine=$1

require_regular_user "Arch system setup"

pacman -Q iwd zram-generator bluez power-profiles-daemon greetd >/dev/null

source "$ROOT_DIR/linux/arch/network.sh"
source "$ROOT_DIR/linux/arch/zram.sh"
source "$ROOT_DIR/linux/arch/services.sh"

if [[ -f "$ROOT_DIR/linux/$system_machine/services.sh" ]]; then
  # shellcheck source=/dev/null
  source "$ROOT_DIR/linux/$system_machine/services.sh"
fi

source "$ROOT_DIR/linux/arch/login-manager.sh"
