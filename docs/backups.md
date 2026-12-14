# Mac backups

After [macOS setup](macos.md) on Pyra or Brighid, install the backup jobs:

```sh
./setup backups pyra     # or: ./setup backups brighid
```

The backup scripts come from the dotfiles. This command writes any missing credentials under `~/.config/*-backup` from 1Password, loads the daily LaunchAgents, and checks that each repository opens. Existing nonempty credential files are kept. Empty files are replaced. Rerun it after fixing a failed check.

It reads these items from the `Backups` vault. Set `BACKUP_1PASSWORD_VAULT` to use another vault.

| Item | Fields | Used by |
| --- | --- | --- |
| `Brighid T5 restic repository`, `Brighid B2 restic repository` | `password` | Brighid |
| `Pi T5 restic repository`, `Pi B2 restic repository` | `password` | Brighid |
| `Pyra T5 restic repository`, `Pyra B2 restic repository` | `password` | Pyra |
| `Backblaze B2 App Key` | `Key ID`, `Application key` | Pyra and Brighid |
| `Backup health checks` | `Brighid T5`, `Brighid B2`, `Pi` (Pigeon ping URLs) | Brighid |

Pyra's jobs connect to `brighid.local`, and Brighid's jobs connect to `rpi.local`. Both use strict host key checking. When a host is missing from `~/.ssh/known_hosts`, setup shows its ED25519 fingerprint and asks before trusting it. Compare the fingerprint with the output of `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub` on that host. The checks need Brighid's T5 mounted and unlocked, SSH from Pyra to `brighid.local`, and SSH from Brighid to `pi@rpi.local`. On the [Pi](raspberry-pi.md), `./setup debian rpi` installs the daily Pi-hole Teleporter export. Set up Pi-hole, Homebridge, and Homebridge's daily instance backups yourself.

## Sign in to 1Password

When the 1Password app's CLI integration is on, setup uses it, and the approval prompt appears on that Mac's screen. Otherwise `op signin` asks for your account password in the terminal. Use the terminal sign-in for a headless Brighid over SSH:

- Leave **Settings → Developer → Integrate with 1Password CLI** off in the app, or run `set -x OP_BIOMETRIC_UNLOCK_ENABLED false` first.
- On a fresh machine, run `op account add` once. It asks for your sign-in address, email, Secret Key, and password.
- Sign in with `op signin | source` in fish before running setup, or let setup sign in for you. The session ends after 30 idle minutes.
- Use an interactive session such as `ssh brighid`. Without a terminal, `op signin` fails with `operation not supported by device`.

## Daily jobs

The [backup profile](../profiles/backups.sh) expects the backup commands in `~/.local/bin` and restic on the path. It installs per-user LaunchAgents under `~/Library/LaunchAgents`. Times use the Mac’s local clock. The Pi export uses a separate [systemd timer](raspberry-pi.md#verify-the-pi-hole-export).

| Mac | Time | LaunchAgent label | Command |
| --- | --- | --- | --- |
| Brighid | 02:00 | `local.brighid-backup-b2` | `brighid-backup --b2` |
| Brighid | 03:00 | `local.brighid-backup` | `brighid-backup` |
| Brighid | 06:00 | `local.rpi-backup` | `rpi-backup` |
| Pyra | 18:00 | `local.pyra-backup` | `pyra-backup --b2` |
| Pyra | 19:00 | `local.pyra-backup-t5` | `pyra-backup` |

## Verify and troubleshoot

Setup loads jobs into the user’s GUI domain before checking access. When connecting over SSH, make sure the account also has a graphical login session on that Mac. A failed repository check can leave the jobs loaded.

For example, inspect the Pi job on Brighid from fish.

```fish
launchctl print gui/(id -u)/local.rpi-backup
tail -n 50 ~/Library/Logs/rpi-backup/stderr.log
tail -n 50 ~/Library/Logs/rpi-backup/stdout.log
```

For other jobs use the label from the table and drop the `local.` prefix for the log directory. Logs appear when the job runs.

The setup checks read each restic repository’s configuration with `cat config`. Brighid also tests noninteractive SSH to the Pi. These checks do not create a snapshot or test a restore. If a check fails, run the command printed in the warning from your home directory to see its full error. Check the mount, SSH access and credentials, then rerun the matching setup command. An unchanged, loaded job is left alone.
