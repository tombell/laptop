#!/usr/bin/env bash
set -euo pipefail

log "Installing Debian packages"

apt_list=$(read_package_list "$ROOT_DIR/linux/debian/packages/apt.txt")
if [[ -n "$apt_list" ]]; then
  mapfile -t apt_packages <<<"$apt_list"
  sudo apt-get update
  sudo apt-get install -y "${apt_packages[@]}"
fi
