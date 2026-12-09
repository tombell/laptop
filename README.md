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
| Mac mini (`Brighid`)             | `./setup macos brighid`    |
| ThinkPad (`thinkpad`)            | `./setup arch os thinkpad` |
| MacBook Air (T2) (`mythra`)      | `./setup arch os macbook`  |
| Raspberry Pi (`rpi`)             | `./setup debian rpi`       |

On either Arch laptop, finish with user setup before rebooting:

```sh
./setup arch user
```

Have your 1Password account ready for SSH key setup on macOS and Arch. Follow the prompts, then start a new login session when setup finishes.

On macOS, setup sets the computer name and installs Xcode from the App Store. If you are not signed in to the App Store, setup warns and continues; sign in and run `sudo mas get 497799835` later.

To reapply your Arch user settings later, run `./setup arch user` again. Run `./setup --help` to see all setup commands.

## Set up backups

After macOS setup on Pyra or Brighid, install the backup jobs:

```sh
./setup backups pyra     # or: ./setup backups brighid
```

The backup scripts come from the dotfiles. This command writes any missing credentials under `~/.config/*-backup` from 1Password, loads the daily LaunchAgents, and checks that each repository opens. Existing credential files are kept. Rerun it after fixing a failed check.

It reads these items from the `Backups` vault (set `BACKUP_1PASSWORD_VAULT` to use another):

| Item | Fields | Used by |
| --- | --- | --- |
| `Brighid T5 restic repository`, `Brighid B2 restic repository` | `password` | Brighid |
| `Pi T5 restic repository`, `Pi B2 restic repository` | `password` | Brighid |
| `Pyra T5 restic repository`, `Pyra B2 restic repository` | `password` | Pyra |
| `Backblaze B2 App Key` | `Key ID`, `Application key` | Pyra and Brighid |
| `Backup health checks` | `Brighid T5`, `Brighid B2`, `Pi` (Pigeon ping URLs) | Brighid |

The checks need Brighid's T5 mounted and unlocked, SSH from Pyra to `brighid.local`, and SSH from Brighid to `pi@rpi.local`. On the Pi, `./setup debian rpi` installs the daily Pi-hole Teleporter export. Pi-hole and Homebridge, with its daily instance backups, must be set up separately.
