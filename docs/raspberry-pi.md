# Raspberry Pi setup

Use a Debian-based Pi with systemd, sudo access and the `pi` group. The backup workflow expects SSH access as `pi@rpi.local` from Brighid. Configure Pi-hole separately so `/usr/bin/pihole-FTL` is available for exports. Homebridge and its daily instance backups also require separate setup.

```sh
./setup debian rpi
```

The [Pi profile](../profiles/rpi.sh) updates the apt index and installs the [package list](../linux/debian/packages/apt.txt) when it contains packages. It sets fish as the login shell, installs the [export service and timer](../linux/debian/backups.sh), then applies the [`rpi` dotfiles](README.md#dotfiles-and-shell) with `rcup -K`. It does not provision an SSH key from 1Password.

## Verify the Pi-hole export

The [persistent timer](../linux/debian/backups/rpi-pihole-export.timer) runs daily at **05:30 Europe/London** and can catch up after downtime. To produce an archive immediately and check the schedule, run these commands on the Pi.

```sh
systemctl list-timers rpi-pihole-export.timer
sudo systemctl start rpi-pihole-export.service
sudo ls -l /var/lib/rpi-backup/teleporter.zip
```

The [Python exporter](../linux/debian/backups/rpi-pihole-export) creates a temporary export, requires one ZIP containing both `pihole.toml` and `gravity.db`, and checks ZIP integrity before replacing the previous archive. The result belongs to `root:pi` with mode 0640. Each successful run replaces the local copy. [Brighid’s backup job](backups.md) handles the scheduled backup separately.

If the service fails, inspect `sudo journalctl -u rpi-pihole-export.service -n 50`. Check that Pi-hole is installed and that the archive timestamp advanced after retrying. An older valid ZIP can still be present after a failed export.
