#!/usr/bin/env bash
set -euo pipefail

log "Installing Debian packages"

mapfile -t apt_packages < <(read_package_list "$ROOT_DIR/linux/debian/packages/apt.txt")
sudo apt-get update
sudo apt-get install -y "${apt_packages[@]}"
