#!/usr/bin/env bash
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/../common/bootstrap.sh"
setup_laptop_root

usage="./setup packages {macos <pyra|mythra|brighid> | arch <thinkpad|macbook> | debian rpi}"
[[ $# -eq 2 ]] || usage_error "$usage"
platform=$1
machine=$2
case "$platform:$machine" in
macos:pyra | macos:mythra | macos:brighid)
  source "$ROOT_DIR/macos/machine.sh" "$machine"
  export HOMEBREW_LAPTOP_MACHINE=$role
  ;;
arch:thinkpad | arch:macbook | debian:rpi) ;;
*) usage_error "$usage" ;;
esac

setup_stage="Package prerequisites"
source "$ROOT_DIR/common/preflight.sh"
check_prerequisites "$platform-packages" "$machine"
if [[ ${LAPTOP_PREFLIGHT:-0} == 1 ]]; then
  log "Preflight passed for packages $platform $machine"
  exit 0
fi

setup_stage="Package installation for $machine"
case "$platform" in
macos) source "$ROOT_DIR/macos/homebrew.sh" ;;
arch) source "$ROOT_DIR/linux/arch/packages.sh" "$machine" ;;
debian) source "$ROOT_DIR/linux/debian/packages.sh" ;;
esac
log "Package installation complete"
