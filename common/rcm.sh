#!/usr/bin/env bash
set -euo pipefail

check_dotfiles() {
  local profile="$HOME/.dotfiles/.rcm/$1"
  local config="$HOME/.rcrc"

  if [[ -d "$HOME/.dotfiles" ]]; then
    [[ -f "$profile" ]] || die "Missing rcm profile $profile. Update ~/.dotfiles first."
  elif [[ -e "$HOME/.dotfiles" || -L "$HOME/.dotfiles" ]]; then
    die "Expected a directory at $HOME/.dotfiles"
  fi
  if [[ -e "$config" || -L "$config" ]] && [[ ! "$config" -ef "$profile" ]]; then
    die "$config already exists. Expected a link to $profile."
  fi
}

setup_dotfiles() {
  local profile="$HOME/.dotfiles/.rcm/$1"
  local config="$HOME/.rcrc"

  ensure_dotfiles
  require_command rcup "set up dotfiles"
  check_dotfiles "$1"
  if [[ ! -e "$config" && ! -L "$config" ]]; then
    ln -s "$profile" "$config"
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
    require_command batcat "build the bat theme cache"
    batcat cache --build
  fi
}
