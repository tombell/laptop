#!/usr/bin/env bash
set -euo pipefail

backup_dir="$ROOT_DIR/linux/debian/backups"

# Brighid pulls this bundle over SSH with ~/.local/bin/rpi-backup-export.
log "Installing the daily Pi-hole Teleporter export"

sudo install -m 0700 -o root -g root "$backup_dir/rpi-pihole-export" /usr/local/sbin/rpi-pihole-export
sudo install -m 0644 -o root -g root \
  "$backup_dir/rpi-pihole-export.service" \
  "$backup_dir/rpi-pihole-export.timer" \
  /etc/systemd/system/
sudo install -d -m 0750 -o root -g pi /var/lib/rpi-backup
sudo systemctl daemon-reload
sudo systemctl enable --now rpi-pihole-export.timer
