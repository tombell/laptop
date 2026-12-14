#!/usr/bin/env bash
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/../../common/bootstrap.sh"
setup_laptop_root

[[ $# -eq 1 ]] || usage_error "./setup arch os thinkpad|macbook"

machine=${1:-}
case "$machine" in
thinkpad)
  machine_name=ThinkPad
  kernel=linux
  ;;
macbook)
  machine_name="T2 MacBook"
  kernel=linux-t2
  ;;
*) usage_error "./setup arch os thinkpad|macbook" ;;
esac

preflight_only arch-os "$machine"

require_regular_user "setup arch os $machine"
log "Setting up Arch Linux on $machine_name"

setup_stage="Boot prerequisites"
source "$ROOT_DIR/linux/arch/bootloader.sh"
# shellcheck source=linux/thinkpad/bootloader.sh
source "$ROOT_DIR/linux/$machine/bootloader.sh"
prepare_bootloader "$machine_name"

setup_stage="System update"
source "$ROOT_DIR/linux/arch/pacman.sh"
setup_stage="AUR setup"
source "$ROOT_DIR/linux/arch/aur.sh"
setup_stage="Arch package installation"
source "$ROOT_DIR/linux/arch/packages.sh" "$machine"

setup_stage="Bootloader installation"
install_bootloader "$machine_name" "$kernel"
setup_stage="Snapshot configuration"
source "$ROOT_DIR/linux/arch/snapshots.sh"
setup_stage="System configuration"
source "$ROOT_DIR/linux/arch/system.sh" "$machine"

log "Arch OS setup complete"
