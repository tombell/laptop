<p align="center">
    <img src="docs/laptop.png" alt="laptop" width="600">
</p>

# laptop

I use these scripts to install packages and apply my settings on my Macs, Arch laptops and Raspberry Pi.

## Get started

Start with an installed operating system, internet access and Git. Run setup as your regular user with sudo access.

On a new Mac, run `xcode-select --install` and wait for the Command Line Tools to finish installing.

On Arch, check the [disk layout](docs/arch.md#check-the-disk-layout-first) before you run setup. Both laptops boot in x86_64 UEFI mode with a FAT EFI partition at `/boot`. They use Btrfs directly on a LUKS mapping, with the `@` subvolume at `/`. Snapper needs a separate subvolume at `/home`, either nested or mounted there.

If you already have a checkout, skip the clone.

```sh
git clone https://github.com/tombell/laptop.git ~/.laptop
cd ~/.laptop
```

Update `~/.dotfiles` if you already have it. On macOS and Arch, have 1Password ready for SSH key setup.

## Run setup

Choose the command for your machine. To [check prerequisites](docs/README.md#check-prerequisites) before making changes, add `preflight` after `./setup`, as in `./setup preflight macos pyra`. Some checks prompt for sudo.

| Machine | System | Command |
| --- | --- | --- |
| Pyra | [macOS](docs/macos.md) | `./setup macos pyra` |
| Mythra | [macOS](docs/macos.md) | `./setup macos mythra` |
| Brighid, Mac mini | [macOS](docs/macos.md) | `./setup macos brighid` |
| ThinkPad | [Arch Linux](docs/arch.md) | `./setup arch os thinkpad` |
| Mythra, T2 MacBook Air | [Arch Linux](docs/arch.md) | `./setup arch os macbook` |
| Raspberry Pi | [Debian](docs/raspberry-pi.md) | `./setup debian rpi` |

**On either Arch laptop, run `./setup arch user` before rebooting.** You can rerun it later to reapply your desktop settings.

On macOS, setup names the Mac and saves its role in `~/.config/laptop/machine`. The Brewfile uses that role to choose packages.

Log out and back in when setup finishes. Run `./setup --help` for the full command list or see the [setup guides](docs/README.md).

## Set up backups

After macOS setup, run `./setup backups pyra` on Pyra or `./setup backups brighid` on Brighid. The [backup guide](docs/backups.md) lists the required 1Password items, SSH connections, daily schedules and checks.

## Check an existing machine

Run `./setup doctor` to check the current machine without changing it. If detection fails, name the profile explicitly with a command like `./setup doctor thinkpad`. See [what doctor checks](docs/README.md#check-an-existing-machine) for details and exit codes.

## Install packages only

Use the [package commands](docs/README.md#install-packages-only) to install software without reapplying your settings. Choose the command for your system and substitute your machine name.

| System | Example |
| --- | --- |
| macOS | `./setup packages macos pyra` |
| Arch Linux | `./setup packages arch thinkpad` |
| Debian | `./setup packages debian rpi` |

## Sync dotfiles

Setup links `~/.rcrc` to your machine's profile in `~/.dotfiles/.rcm`. If a different `~/.rcrc` already exists, setup stops and leaves it alone.

To sync later, preview the links with `lsrc -F`. Run `rcup` on macOS or Arch and `rcup -K` on the Pi. The [dotfiles README](https://github.com/tombell/dotfiles#readme) covers migration without a full setup.

## Development

Run [`bin/check`](docs/README.md#changing-the-scripts) before committing. It requires Ruby, Python 3, ShellCheck and shfmt. On macOS, install the shell tools with `brew install shellcheck shfmt`.

To check only the [Linux package lists](docs/README.md#validate-package-lists), run `python3 -B checks/packages.py`.
