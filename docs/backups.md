# Mac backups

Finish [macOS setup](macos.md) on Pyra or Brighid. Before you run the backup command, [check the T5 and SSH connections](#prepare-the-drives-and-ssh-connections) and review the [1Password sign-in options](#sign-in-to-1password).

```sh
./setup backups pyra     # or: ./setup backups brighid
```

The backup scripts come from your dotfiles. Setup fetches credentials from 1Password for missing or empty files under `~/.config/*-backup`. It keeps files that already contain credentials. It then loads the daily LaunchAgents and checks access to each repository.

Setup reads these items from the `Backups` vault. Set `BACKUP_1PASSWORD_VAULT` to use a different vault.

| Item | Fields | Used by |
| --- | --- | --- |
| `Brighid T5 restic repository`, `Brighid B2 restic repository` | `password` | Brighid |
| `Pi T5 restic repository`, `Pi B2 restic repository` | `password` | Brighid |
| `Pyra T5 restic repository`, `Pyra B2 restic repository` | `password` | Pyra |
| `Backblaze B2 App Key` | `Key ID`, `Application key` | Pyra and Brighid |
| `Backup health checks` | `Brighid T5`, `Brighid B2`, `Pi` for the Pigeon ping URLs | Brighid |

## Prepare the drives and SSH connections

Mount and unlock the T5 on Brighid. Check that Pyra can reach `brighid.local` over SSH and that Brighid can reach `pi@rpi.local`.

Both connections use strict host key checking. If a host is missing from `~/.ssh/known_hosts`, setup shows its ED25519 fingerprint. Run `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub` on the destination host. Accept the key only if the fingerprints match.

On the [Pi](raspberry-pi.md), `./setup debian rpi` schedules the daily Pi-hole Teleporter export. Set up Pi-hole, Homebridge and Homebridge's daily instance backups separately.

## Sign in to 1Password

With 1Password CLI integration on, the approval prompt appears on the Mac's screen. With it off, `op signin` asks for your account password in the terminal.

To sign in to Brighid over SSH without access to its screen, follow these steps.

1. Open an interactive session with `ssh brighid`. Without a terminal, `op signin` fails with `operation not supported by device`.
2. In the 1Password app, open Settings, then Developer. Leave "Integrate with 1Password CLI" off, or run `set -x OP_BIOMETRIC_UNLOCK_ENABLED false` in fish.
3. On a new Mac, run `op account add` once. Enter your sign-in address, email, Secret Key and password.
4. In fish, run `op signin | source` or let setup sign in for you. The session expires after 30 minutes of inactivity.

## Daily jobs

The [backup profile](../profiles/backups.sh) looks for the scripts in `~/.local/bin` and for `restic` on your `PATH`. It writes LaunchAgents to `~/Library/LaunchAgents`. Each Mac uses its own local time. The Pi runs its export on a separate [systemd timer](raspberry-pi.md#verify-the-pi-hole-export).

| Mac | Time | LaunchAgent label | Command |
| --- | --- | --- | --- |
| Brighid | 02:00 | `local.brighid-backup-b2` | `brighid-backup --b2` |
| Brighid | 03:00 | `local.brighid-backup` | `brighid-backup` |
| Brighid | 06:00 | `local.rpi-backup` | `rpi-backup` |
| Pyra | 18:00 | `local.pyra-backup` | `pyra-backup --b2` |
| Pyra | 19:00 | `local.pyra-backup-t5` | `pyra-backup` |

## Verify and troubleshoot

Log in to the Mac's desktop with the account that runs the jobs, even if you run setup over SSH. Setup loads the jobs into that desktop session before it checks repository access. Jobs may stay loaded after a failed check.

To inspect the Pi job, run these commands in fish on Brighid.

```fish
launchctl print gui/(id -u)/local.rpi-backup
tail -n 50 ~/Library/Logs/rpi-backup/stderr.log
tail -n 50 ~/Library/Logs/rpi-backup/stdout.log
```

For another job, use its label from the table. Drop the `local.` prefix to get the log directory name. The logs appear when the job runs.

Setup runs `cat config` against each restic repository. Brighid also tests SSH access to the Pi without a password prompt. These checks don't create a snapshot or test a restore.

If a check fails, run the command from the warning in your home directory to see the full error. Check the T5 mount, SSH access and credentials. Fix the problem and rerun setup. Setup skips any job that is already loaded with the same configuration.
