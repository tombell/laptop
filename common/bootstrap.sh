#!/usr/bin/env bash
set -euo pipefail

setup_laptop_root() {
  ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
  export ROOT_DIR
  setup_stage="Initialising setup"
  set -E
  trap 'report_setup_error "$?" "${BASH_SOURCE[0]:-setup}" "$LINENO"' ERR
}

report_setup_error() {
  local status=$1 file=$2 line=$3

  # Let the caller report failed substitutions. Bash 3.2 can skip the
  # caller's ERR trap for a failing subshell, so report inside it there.
  if [[ $- != *e* ]] || ((BASH_SUBSHELL > 0 && BASH_VERSINFO[0] >= 4)); then
    return "$status"
  fi

  printf 'Error: %s failed (%s:%s, exit status %s)\n' \
    "$setup_stage" "${file#"$ROOT_DIR"/}" "$line" "$status" >&2
  exit "$status"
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

read_package_list() {
  sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e '/^$/d' "$@" | sort -u
}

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

preflight_only() {
  [[ ${LAPTOP_PREFLIGHT:-0} == 1 ]] || return 0

  source "$ROOT_DIR/common/preflight.sh"
  check_prerequisites "$@"
  log "Preflight passed for $*"
  exit 0
}
