# Raspberry Pi setup

Use a Debian-based Pi with systemd, sudo access and the `pi` group. For backups, make sure Brighid can connect to `pi@rpi.local` over SSH.

Install Pi-hole separately. The exporter needs `/usr/bin/pihole-FTL`. Set up Homebridge and its daily instance backups separately too.

```sh
./setup debian rpi
```

The [Pi profile](../profiles/rpi.sh) refreshes the apt index and installs the [listed packages](../linux/debian/packages/apt.txt) unless the list is empty. It sets fish as your login shell and installs the [export service and timer](../linux/debian/backups.sh). It then applies the [`rpi` dotfiles](README.md#dotfiles-and-shell) with `rcup -K`. The Pi profile skips SSH key setup.

## Verify the Pi-hole export

The [timer](../linux/debian/backups/rpi-pihole-export.timer) runs daily at 05:30 London time. If the Pi was off, the timer catches up when it starts again. Run these commands on the Pi to check the schedule and create an archive now.

```sh
systemctl list-timers rpi-pihole-export.timer
sudo systemctl start rpi-pihole-export.service
sudo ls -l /var/lib/rpi-backup/teleporter.zip
```

The [exporter](../linux/debian/backups/rpi-pihole-export) runs Teleporter in a temporary directory. It expects one ZIP file with both `pihole.toml` and `gravity.db`. It checks the ZIP for corruption before replacing the previous archive.

The Pi keeps one local copy with owner `root:pi` and mode `0640`. [Brighid's backup job](backups.md) runs on its own schedule.

If the export fails, the previous ZIP may still be there. Read the service log with `sudo journalctl -u rpi-pihole-export.service -n 50` and check that Pi-hole is installed. After you retry, check that the timestamp on `teleporter.zip` has changed.
