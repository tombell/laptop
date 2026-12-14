<p align="center">
    <img src="docs/laptop.png" alt="laptop" width="600">
</p>

# laptop

Setup scripts for my Macs, Arch laptops and Raspberry Pi.

[Setup guides](docs/README.md) · [macOS](docs/macos.md) · [Arch Linux](docs/arch.md) · [Raspberry Pi](docs/raspberry-pi.md) · [Backups](docs/backups.md)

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

To check prerequisites first, insert `preflight` before any command below, for example `./setup preflight macos pyra`. The [preflight guide](docs/README.md#check-prerequisites) explains what each check covers and when sudo can prompt.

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

On macOS, setup sets the computer name and records the machine role in `~/.config/laptop/machine` for the Brewfile.

To reapply your Arch user settings later, run `./setup arch user` again. Run `./setup --help` to see all setup commands.

## Install packages only

On a configured machine, run `./setup packages macos pyra`, `./setup packages arch thinkpad` or `./setup packages debian rpi` with the matching machine name. See [package maintenance](docs/README.md#install-packages-only) for prerequisites and update behaviour.

The [Linux package checks](docs/README.md#validate-package-lists) require Python 3.

## Check an existing machine

Run `./setup doctor` as your regular user to check the current machine without applying changes. If detection fails, specify a profile, for example `./setup doctor thinkpad`. See [doctor checks](docs/README.md#check-an-existing-machine) for coverage and exit codes.

## Sync dotfiles

Setup links `~/.rcrc` to the matching profile in `~/.dotfiles/.rcm`. Update existing dotfiles checkouts before running setup. If a different `~/.rcrc` exists, setup stops and leaves it in place.

For subsequent syncs, preview the links with `lsrc -F` and run `rcup` (`rcup -K` on the Pi). The dotfiles README covers migration without a full setup.

## Set up backups

After macOS setup, run `./setup backups pyra` or `./setup backups brighid` on the matching Mac. See the [backup guide](docs/backups.md) for the 1Password items, SSH access, schedules and checks.

## Develop

Run `bin/check` before committing. Install the shell tools with `brew install shellcheck shfmt` and ensure Ruby and Python 3 are available. See [development checks](docs/README.md#changing-the-scripts) for details.
