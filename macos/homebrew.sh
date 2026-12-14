#!/usr/bin/env bash
set -euo pipefail

install_homebrew() {
  local installer="$1/install.sh"
  curl -q --proto '=https' -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh -o "$installer" || return
  [[ -s "$installer" ]] || die "Homebrew installer download was empty"
  /bin/bash -n "$installer" || die "Invalid Homebrew installer syntax"
  NONINTERACTIVE=1 /bin/bash "$installer"
}

if ! command -v brew &>/dev/null && [[ ! -x /opt/homebrew/bin/brew ]]; then
  require_command curl "install Homebrew"
  log "Installing Homebrew"
  with_temp_dir install_homebrew
fi

if ! command -v brew &>/dev/null; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

require_command brew "install Homebrew formulae and casks"

log "Installing Homebrew formulae and casks"
brew bundle --file "$ROOT_DIR/macos/Brewfile"
