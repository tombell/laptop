#!/usr/bin/env bash
set -euo pipefail

source "$ROOT_DIR/linux/shared/config.sh"

backup_dir="$ROOT_DIR/linux/debian/backups"

log "Installing the daily Pi-hole Teleporter export"

python3 -c 'import sys; compile(sys.stdin.buffer.read(), "rpi-pihole-export", "exec")' <"$backup_dir/rpi-pihole-export"
install_config /usr/local/sbin/rpi-pihole-export executable <"$backup_dir/rpi-pihole-export"

sudo systemd-analyze verify "$backup_dir/rpi-pihole-export.service" "$backup_dir/rpi-pihole-export.timer"
for unit in rpi-pihole-export.service rpi-pihole-export.timer; do
  install_config "/etc/systemd/system/$unit" <"$backup_dir/$unit"
done
sudo install -d -m 0750 -o root -g pi /var/lib/rpi-backup
sudo systemctl daemon-reload
sudo systemctl enable --now rpi-pihole-export.timer
