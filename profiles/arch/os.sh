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

require_regular_user "setup arch os $machine"
log "Setting up Arch Linux on $machine_name"

source "$ROOT_DIR/linux/arch/bootloader.sh"
# shellcheck source=linux/thinkpad/bootloader.sh
source "$ROOT_DIR/linux/$machine/bootloader.sh"
prepare_bootloader "$machine_name"

source "$ROOT_DIR/linux/arch/pacman.sh"
source "$ROOT_DIR/linux/arch/aur.sh"
source "$ROOT_DIR/linux/arch/packages.sh" "$machine"

install_bootloader "$machine_name" "$kernel"
source "$ROOT_DIR/linux/arch/snapshots.sh"
source "$ROOT_DIR/linux/arch/system.sh" "$machine"

log "Arch OS setup complete"
