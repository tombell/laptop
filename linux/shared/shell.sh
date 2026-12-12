#!/usr/bin/env bash
set -euo pipefail

if [ "$(getent passwd "$USER" | cut -d: -f7)" != /usr/bin/fish ]; then
  log "Setting login shell to fish"
  chsh -s /usr/bin/fish
fi
