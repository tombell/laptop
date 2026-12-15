# Setup guides

[Clone the repository](../README.md#get-started), then run `./setup` from `~/.laptop` as your regular user. You'll need sudo access. Run `./setup --help` for the full command list.

| Goal | Guide |
| --- | --- |
| Configure Pyra, Mythra or Brighid | [macOS](macos.md) |
| Prepare disks, repair Limine or restore a Snapper snapshot | [Arch installation and recovery](arch-recovery.md) |
| Set up a ThinkPad or T2 MacBook, then configure the desktop | [Arch Linux](arch.md) |
| Configure the Pi and schedule Pi-hole exports | [Raspberry Pi](raspberry-pi.md) |
| Connect the machines and schedule restic jobs | [Backups](backups.md) |

## Check prerequisites

Add `preflight` after `./setup` to check a profile before you run it. On Arch, finish system setup before you check the user profile. On a Mac, finish macOS setup before you check backups.

| Example | Checks |
| --- | --- |
| `./setup preflight macos pyra` | macOS, Command Line Tools, bootstrap commands, dotfiles conflicts and sudo |
| `./setup preflight arch os thinkpad` | x86_64 Arch, boot tools, UEFI, Btrfs layout, EFI mount and encrypted root mapping |
| `./setup preflight arch user` | Arch desktop prerequisites, systemd user session, dotfiles and 1Password CLI when SSH keys are missing |
| `./setup preflight debian rpi` | ARM Debian, apt, systemd tools, Python, the pi group, dotfiles and sudo |
| `./setup preflight backups brighid` | macOS, backup executables, GUI session and 1Password CLI when credentials are missing |

Use the same machine name as for setup. On Macs and the Pi, `sudo -v` may prompt for your password and refresh your sudo credentials. On Arch, the system check uses sudo to read the LUKS UUID.

Preflight leaves packages, dotfiles and scheduled jobs alone. It doesn't fetch secrets from 1Password, test downloads or connect to backup repositories.

Preflight returns 0 if the checks pass, even if it prints warnings. It returns 2 for invalid arguments. If a check fails, fix the first problem and try again. Remove `preflight` when you're ready to run setup.

## Install packages only

Choose the command for your machine. You need the package managers listed below. To check first, run the command with `preflight`, as in `./setup preflight packages arch macbook`. Linux checks may prompt for sudo.

| Command | Behaviour |
| --- | --- |
| `./setup packages macos pyra` or `./setup packages macos mythra` | Run Homebrew Bundle for the personal role |
| `./setup packages macos brighid` | Run Homebrew Bundle for the mini role |
| `./setup packages arch thinkpad` or `./setup packages arch macbook` | Install common, desktop and hardware packages with pacman and yay |
| `./setup packages debian rpi` | Refresh the apt index and install the Pi package list |

Homebrew Bundle may upgrade dependencies. The role you select applies to this run only. Setup leaves the saved role and computer name alone.

On Arch, pacman uses its current package databases. Run system upgrades separately. The package command leaves pacman and makepkg settings alone.

Package managers still run their usual hooks. Setup skips the bootloader, services, dotfiles, login shell, credentials and preferences. Removing a package from a list leaves it installed.

## Check an existing machine

Run `./setup doctor` in your regular login session. It prints each result and totals the passes and failures. It runs without sudo and leaves your settings and jobs alone. It never fetches secrets or runs a backup.

Doctor reads `LocalHostName` on macOS and the hardware vendor and model on Arch. It selects the Pi profile on ARM Debian. To override detection, pass a profile name, as in `./setup doctor thinkpad`.

| Profiles | Checks |
| --- | --- |
| All | Expected rcm profile and fish login shell |
| `pyra`, `mythra`, `brighid` | Computer names, saved role, Homebrew and Brewfile dependencies |
| `pyra`, `brighid` | Backup LaunchAgent files and jobs in your desktop session |
| `thinkpad`, `macbook` | Installed Arch packages, enabled system services and active user audio and keyring services |
| `rpi` | Debian packages, enabled and active Pi-hole timer, and a nonempty export archive |

On Macs and Arch laptops, doctor also checks who owns the SSH keys and their permissions. It runs `mise ls --missing --offline` in your home directory.

A backup job may be loaded even if its last run failed. An archive may be out of date. Check the [backup logs](backups.md#verify-and-troubleshoot) or [Pi export timestamp](raspberry-pi.md#verify-the-pi-hole-export).

Doctor returns 0 when all checks pass and 2 for invalid arguments. It returns 1 if a check fails or it can't identify the machine or use the requested profile.

If the Brewfile check fails, run `brew bundle check --no-upgrade --verbose --file macos/Brewfile` from the repository root to see which packages need attention.

## How setup runs

[`setup`](../setup) selects a [profile](../profiles). The profile loads [bootstrap.sh](../common/bootstrap.sh) to find the repository root. It then runs the steps in order. Use `./setup` because most steps share the profile's Bash variables and functions.

Setup has no global dry run or rollback. If a step fails, earlier changes stay in place. **If the bootloader step fails, check the [Arch guide](arch.md) before rebooting.**

For unexpected failures, setup prints the stage, file, line number and exit status to standard error. A message like `Error: Mac configuration failed (profiles/macos.sh:29, exit status 1)` tells you where to look. Read the output just above it for the cause.

The error handler leaves out the command and its arguments. Individual tools may print their own diagnostics. A subshell error may point to the caller. Bash 3.2 sometimes reports both the failed function and its pipeline. Usage and prerequisite errors have their own messages.

## Linux configuration writes

The [Linux installer](../linux/shared/config.sh) writes each file to a temporary path in the destination directory. After the checks pass, it renames the file into place. For networkd and zram defaults, it uses a hard link so an existing file or symlink takes precedence, even if you create it during setup.

On Arch, Bash checks the syntax of the Limine defaults and mkinitcpio files. Setup checks the network and zram templates for required sections. Python parses the greetd configuration as TOML.

On the Pi, setup checks the exporter's Python syntax before replacing it. It runs `systemd-analyze verify` on the service and timer before installing either unit.

Setup replaces one file at a time. If the next file fails validation, the previous replacement stays in place. Use the platform guide to check the boot entries or services before you restart.

## Dotfiles and shell

[Setup](../common/rcm.sh) clones [tombell/dotfiles](https://github.com/tombell/dotfiles) if `~/.dotfiles` is missing. Update an existing checkout yourself before setup if you need newer profiles.

Setup links `~/.rcrc` to `~/.dotfiles/.rcm/<profile>`. Use the lowercase computer name on Macs, `arch` on either Arch laptop and `rpi` on the Pi. If a different file or link already exists, setup leaves it alone. Run `ls -l ~/.rcrc` and resolve the conflict before retrying.

Preview links with `lsrc -F`. To apply them, run `rcup` on macOS or Arch and `rcup -K` on the Pi. Full setup also rebuilds the bat theme cache and sets fish as your login shell. Log out and back in to start fish.

## SSH keys on macOS and Arch

[SSH setup](../common/ssh.sh) fills in missing key files using the `Personal` item in the `Personal` 1Password vault. It copies `private key` to `~/.ssh/Personal` and `public key` to `~/.ssh/Personal.pub`. See [Sign in to 1Password](backups.md#sign-in-to-1password) for terminal access.

Setup keeps existing keys. If you have only one file, check that it matches the key in 1Password before you rerun setup. Setup sets permissions to `700` for `~/.ssh`, `600` for the private key and `644` for the public key.

## Validate package lists

Run `python3 -B checks/packages.py` from the repository root or use [`bin/check`](../bin/check). The [validator](../checks/packages.py) reads the original Linux lists and reports all errors at once. For duplicates and conflicts between pacman and the AUR, it shows both file locations.

Both Arch profiles use `common` and `desktop`. Each adds its own hardware directory, so the same package may appear in both hardware directories. Keep `pacman.txt` and `aur.txt` in each directory, even when empty. The validator checks Debian's `apt.txt` separately.

List one package per line without command options. The reader ignores blank lines, surrounding whitespace and `#` comments. Validation runs offline, so it can't tell you whether a repository carries a package.

## Changing the scripts

Change the order of steps in the [profile](../profiles). Edit package selections in the [Brewfile](../macos/Brewfile), [Arch lists](../linux/arch/packages) or [Pi list](../linux/debian/packages/apt.txt). Setup removes duplicate Linux packages before installation.

Run [`bin/check`](../bin/check) before committing. The [GitHub Actions workflow](../.github/workflows/check.yml) runs the same command on Ubuntu and macOS for pushes and pull requests. It requires Bash, ShellCheck, shfmt, Ruby and Python 3.

The checks lint shell scripts and verify their formatting. They check the Brewfile's Ruby syntax, the Pi-hole exporter's Python syntax and the Linux package lists. The tests cover setup behaviour and local Markdown links and headings. They skip external URLs.

Run the tests alone with `python3 -B -m unittest discover -s tests -v`. They use Python's standard library. Setup tests use temporary home directories and stand-ins for external commands. They inspect the generated LaunchAgent files without installing packages or booting a machine.
