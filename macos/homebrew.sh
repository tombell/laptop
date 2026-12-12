#!/usr/bin/env bash
set -euo pipefail

if ! command -v brew &>/dev/null && [[ ! -x /opt/homebrew/bin/brew ]]; then
  require_command curl "install Homebrew"
  log "Installing Homebrew"
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

if ! command -v brew &>/dev/null; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

require_command brew "install Homebrew formulae and casks"

log "Installing Homebrew formulae and casks"
brew bundle --file "$ROOT_DIR/macos/Brewfile"
