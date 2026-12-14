#!/usr/bin/env bash
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/../../common/bootstrap.sh"
setup_laptop_root

[[ $# -eq 0 ]] || usage_error "./setup arch user"

preflight_only arch-user

require_regular_user "setup arch user"
systemctl --user show-environment >/dev/null || {
  die "A running systemd user session is required for user configuration"
}

log "Setting up Arch user configuration"

source "$ROOT_DIR/common/rcm.sh"
source "$ROOT_DIR/common/ssh.sh"

setup_stage="Dotfiles setup"
setup_dotfiles arch
setup_stage="Desktop setup"
source "$ROOT_DIR/linux/shared/desktop.sh"
setup_stage="Audio setup"
source "$ROOT_DIR/linux/shared/audio.sh"

setup_stage="SSH key setup"
setup_ssh_key "Personal" "Personal"

setup_stage="Login shell setup"
source "$ROOT_DIR/linux/shared/shell.sh"
setup_stage="Mise tool installation"
source "$ROOT_DIR/common/mise.sh"

log "Arch user setup complete"
