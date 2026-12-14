#!/usr/bin/env bash
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/../common/bootstrap.sh"
setup_laptop_root

[[ $# -eq 0 ]] || usage_error "./setup debian rpi"

preflight_only rpi

require_regular_user "setup debian rpi"
log "Setting up Raspberry Pi"

source "$ROOT_DIR/common/rcm.sh"

setup_stage="Debian package installation"
source "$ROOT_DIR/linux/debian/packages.sh"
setup_stage="Login shell setup"
source "$ROOT_DIR/linux/shared/shell.sh"
setup_stage="Pi-hole export setup"
source "$ROOT_DIR/linux/debian/backups.sh"

setup_stage="Dotfiles setup"
setup_dotfiles rpi

log "Raspberry Pi setup complete"
