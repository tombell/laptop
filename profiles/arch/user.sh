#!/usr/bin/env bash
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/../../common/bootstrap.sh"
setup_laptop_root

[[ $# -eq 0 ]] || usage_error "./setup arch user"

require_regular_user "setup arch user"
systemctl --user show-environment >/dev/null || {
  die "A running systemd user session is required for user configuration"
}

log "Setting up Arch user configuration"

source "$ROOT_DIR/common/rcm.sh"
source "$ROOT_DIR/common/ssh.sh"

ensure_dotfiles
setup_dotfiles arch
source "$ROOT_DIR/linux/shared/desktop.sh"
source "$ROOT_DIR/linux/shared/audio.sh"

setup_ssh_key "Personal" "Personal"

source "$ROOT_DIR/linux/shared/shell.sh"
source "$ROOT_DIR/common/mise.sh"

log "Arch user setup complete"
