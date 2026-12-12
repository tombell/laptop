#!/usr/bin/env bash
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/../common/bootstrap.sh"
setup_laptop_root

[[ $# -eq 0 ]] || usage_error "./setup debian rpi"

require_regular_user "setup debian rpi"
log "Setting up Raspberry Pi"

source "$ROOT_DIR/common/rcm.sh"

source "$ROOT_DIR/linux/debian/packages.sh"
source "$ROOT_DIR/linux/shared/shell.sh"
source "$ROOT_DIR/linux/debian/backups.sh"

ensure_dotfiles
setup_dotfiles rpi

log "Raspberry Pi setup complete"
