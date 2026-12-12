#!/usr/bin/env bash
set -euo pipefail

setup_dotfiles() {
  local profile="$HOME/.dotfiles/.rcm/$1"
  local config="$HOME/.rcrc"

  require_command rcup "set up dotfiles"
  [[ -f "$profile" ]] || die "Missing rcm profile $profile. Update ~/.dotfiles first."
  if [[ ! -e "$config" && ! -L "$config" ]]; then
    ln -s "$profile" "$config"
  elif [[ ! "$config" -ef "$profile" ]]; then
    die "$config already exists. Expected a link to $profile."
  fi

  log "Applying dotfiles with rcm ($1)"
  if [[ "$1" == rpi ]]; then
    RCRC="$config" rcup -K
  else
    RCRC="$config" rcup
  fi

  log "Building the bat theme cache"
  if command -v bat >/dev/null; then
    bat cache --build
  else
    # Debian provides bat as batcat.
    require_command batcat "build the bat theme cache"
    batcat cache --build
  fi
}
