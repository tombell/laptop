#!/usr/bin/env bash
set -euo pipefail

log "Configuring Btrfs snapshots"

require_command snapper "configure Btrfs snapshots"

snapper_configs=$(sudo snapper --csvout list-configs --columns config 2>/dev/null || true)

if ! grep -qx root <<<"$snapper_configs"; then
  sudo snapper -c root create-config /
fi

if ! grep -qx home <<<"$snapper_configs"; then
  sudo snapper -c home create-config /home
fi

sudo sed -i 's/^TIMELINE_CREATE="yes"/TIMELINE_CREATE="no"/' /etc/snapper/configs/{root,home}
sudo sed -i 's/^NUMBER_LIMIT="50"/NUMBER_LIMIT="5"/' /etc/snapper/configs/{root,home}
sudo sed -i 's/^NUMBER_LIMIT_IMPORTANT="10"/NUMBER_LIMIT_IMPORTANT="5"/' /etc/snapper/configs/{root,home}
