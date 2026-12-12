#!/usr/bin/env bash
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/../common/bootstrap.sh"
setup_laptop_root

case "${1:-}" in
pyra)
  computer_name=Pyra
  role=personal
  dotfiles_tags=(macos personal ai)
  ;;
mythra)
  computer_name=Mythra
  role=personal
  dotfiles_tags=(macos personal ai)
  ;;
brighid)
  computer_name=Brighid
  role=mini
  dotfiles_tags=(macos mini ai)
  ;;
*)
  die "Usage: $0 pyra|mythra|brighid"
  ;;
esac

export HOMEBREW_LAPTOP_MACHINE=$role
mkdir -p "$HOME/.config/laptop"
printf '%s\n' "$role" >"$HOME/.config/laptop/machine"

log "Setting up $computer_name ($role) macOS machine"

source "$ROOT_DIR/common/rcm.sh"
source "$ROOT_DIR/common/ssh.sh"

source "$ROOT_DIR/macos/computer-name.sh"
set_computer_name "$computer_name"

source "$ROOT_DIR/macos/homebrew.sh"
source "$ROOT_DIR/macos/xcode.sh"

source "$ROOT_DIR/macos/shell.sh"

ensure_dotfiles
setup_dotfiles "${dotfiles_tags[@]}"

setup_ssh_key "Personal" "Personal"

source "$ROOT_DIR/macos/defaults.sh"
source "$ROOT_DIR/common/mise.sh"

log "macOS setup complete"
