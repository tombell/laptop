#!/usr/bin/env bash
set -euo pipefail

build_yay() {
  local temp_dir=$1

  git clone https://aur.archlinux.org/yay.git "$temp_dir/yay"
  (cd "$temp_dir/yay" && makepkg -si --noconfirm --rmdeps)
}

log "Configuring makepkg"

sudo sed -i '/^OPTIONS=(/s/\(^.*\s\)\(debug\)\(\s.*$\)/\1!debug\3/' /etc/makepkg.conf

log "Installing AUR build dependencies"
sudo pacman -S --noconfirm --needed base-devel git

if ! command -v yay &>/dev/null; then
  require_command git "install yay"
  log "Installing yay"
  with_temp_dir build_yay
fi
