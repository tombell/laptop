#!/usr/bin/env bash
set -euo pipefail

setup_laptop_root() {
  ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
  export ROOT_DIR
}

log() {
  printf '==> %s\n' "$*"
}

warn() {
  printf 'Warning: %s\n' "$*" >&2
}

die() {
  printf 'Error: %s\n' "$*" >&2
  exit 1
}

usage_error() {
  printf 'Usage: %s\n' "$*" >&2
  exit 2
}

require_regular_user() {
  if [[ "$EUID" -eq 0 ]]; then
    die "Run $1 as your regular user with sudo access"
  fi
}

require_command() {
  local command_name=$1
  local reason=${2:-run this script}

  command -v "$command_name" >/dev/null || die "$command_name is required to ${reason}"
}

# Manifests accept one package per line, optional # reasons, and blank lines.
read_package_list() {
  sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e '/^$/d' "$@" | sort -u
}

# Run a command with a fresh temporary directory appended to its arguments.
# The subshell keeps errexit and removes the directory however it exits.
with_temp_dir() (
  temp_dir=$(mktemp -d)
  trap 'rm -rf "$temp_dir"' EXIT
  "$@" "$temp_dir"
)

ensure_dotfiles() {
  if [ ! -d "$HOME/.dotfiles" ]; then
    require_command git "clone dotfiles"
    log "Cloning dotfiles"
    git clone https://github.com/tombell/dotfiles.git "$HOME/.dotfiles"
  fi
}

signin_1password() {
  local session_exports
  require_command op "sign in to 1Password"
  log "Signing in to 1Password"
  session_exports=$(op signin) || return
  eval "$session_exports"
}
