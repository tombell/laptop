<p align="center">
    <img src="docs/laptop.png" alt="laptop" width="600">
</p>

# laptop

Setup scripts for my Macs and Linux laptops

## Get started

Start with a working OS, internet access, Git, and sudo access. Run setup as your regular user. These scripts apply my personal settings.

Both Arch profiles expect x86_64 UEFI boot, a FAT EFI system partition mounted at `/boot`, and Btrfs subvolume `@` mounted at `/` on a directly mapped LUKS volume. Snapper also needs a separate Btrfs subvolume at `/home`, either nested or mounted there.

On a fresh Mac, install the Command Line Tools first:

```sh
xcode-select --install
```

Clone the repository, or use your existing checkout:

```sh
git clone https://github.com/tombell/laptop.git ~/.laptop
cd ~/.laptop
```

## Run setup

| Machine                          | Command                    |
| -------------------------------- | -------------------------- |
| Personal Mac (`Pyra`)            | `./setup macos pyra`       |
| Personal Mac (`Mythra`)          | `./setup macos mythra`     |
| Mac mini (`Brighid`)             | `./setup macos brighid`    |
| ThinkPad (`thinkpad`)            | `./setup arch os thinkpad` |
| MacBook Air (T2) (`mythra`)      | `./setup arch os macbook`  |
| Raspberry Pi (`rpi`)             | `./setup debian rpi`       |

On either Arch laptop, finish with user setup before rebooting:

```sh
./setup arch user
```

Have your 1Password account ready for SSH key setup on macOS and Arch. Follow the prompts, then start a new login session when setup finishes.

On macOS, setup sets the computer name, records the machine role in `~/.config/laptop/machine` for the Brewfile, and installs Xcode from the App Store. If you are not signed in to the App Store, setup warns and continues. Sign in and run `sudo mas get 497799835` later.

To reapply your Arch user settings later, run `./setup arch user` again. Run `./setup --help` to see all setup commands.

## Sync dotfiles

Setup links `~/.rcrc` to the matching profile in `~/.dotfiles/.rcm`. Update existing dotfiles checkouts before running setup. If a different `~/.rcrc` exists, setup stops and leaves it in place.

For subsequent syncs, preview the links with `lsrc -F` and run `rcup` (`rcup -K` on the Pi). The dotfiles README covers migration without a full setup.

## Set up backups

After macOS setup on Pyra or Brighid, install the backup jobs:

```sh
./setup backups pyra     # or: ./setup backups brighid
```

The backup scripts come from the dotfiles. This command writes any missing credentials under `~/.config/*-backup` from 1Password, loads the daily LaunchAgents, and checks that each repository opens. Existing credential files are kept. Rerun it after fixing a failed check.

It reads these items from the `Backups` vault. Set `BACKUP_1PASSWORD_VAULT` to use another vault.

| Item | Fields | Used by |
| --- | --- | --- |
| `Brighid T5 restic repository`, `Brighid B2 restic repository` | `password` | Brighid |
| `Pi T5 restic repository`, `Pi B2 restic repository` | `password` | Brighid |
| `Pyra T5 restic repository`, `Pyra B2 restic repository` | `password` | Pyra |
| `Backblaze B2 App Key` | `Key ID`, `Application key` | Pyra and Brighid |
| `Backup health checks` | `Brighid T5`, `Brighid B2`, `Pi` (Pigeon ping URLs) | Brighid |

Pyra's jobs connect to `brighid.local`, and Brighid's jobs connect to `rpi.local`. Both use strict host key checking. When a host is missing from `~/.ssh/known_hosts`, setup shows its ED25519 fingerprint and asks before trusting it. Compare the fingerprint with the output of `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub` on that host. The checks need Brighid's T5 mounted and unlocked, SSH from Pyra to `brighid.local`, and SSH from Brighid to `pi@rpi.local`. On the Pi, `./setup debian rpi` installs the daily Pi-hole Teleporter export. Set up Pi-hole, Homebridge, and Homebridge's daily instance backups yourself.

### Sign in to 1Password

When the 1Password app's CLI integration is on, setup uses it, and the approval prompt appears on that Mac's screen. Otherwise `op signin` asks for your account password in the terminal. Use the terminal sign-in for a headless Brighid over SSH:

- Leave **Settings → Developer → Integrate with 1Password CLI** off in the app, or run `set -x OP_BIOMETRIC_UNLOCK_ENABLED false` first.
- On a fresh machine, run `op account add` once. It asks for your sign-in address, email, Secret Key, and password.
- Sign in with `op signin | source` in fish before running setup, or let setup sign in for you. The session ends after 30 idle minutes.
- Use an interactive session such as `ssh brighid`. Without a terminal, `op signin` fails with `operation not supported by device`.

## Develop

Run `bin/check` before committing. It runs shellcheck and shfmt (`-i 2`). Install them with `brew install shellcheck shfmt`.
