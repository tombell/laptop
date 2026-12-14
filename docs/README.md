# Setup guides

Start with the [checkout instructions](../README.md#get-started). Run commands from `~/.laptop` as your regular user with sudo access. Use `./setup --help` to list the supported commands.

| Goal | Guide |
| --- | --- |
| Configure Pyra, Mythra or Brighid | [macOS](macos.md) |
| Prepare disks, repair Limine or restore a Snapper snapshot | [Arch installation and recovery](arch-recovery.md) |
| Set up a ThinkPad or T2 MacBook, then configure the desktop | [Arch Linux](arch.md) |
| Configure the Pi and schedule Pi-hole exports | [Raspberry Pi](raspberry-pi.md) |
| Connect the machines and schedule restic jobs | [Backups](backups.md) |

## Check prerequisites

Insert `preflight` after `./setup` to check one profile without provisioning it. Choose the command matching the machine and stage. Check Arch user setup after OS setup, and check backups after macOS setup.

| Example | Checks |
| --- | --- |
| `./setup preflight macos pyra` | macOS, Command Line Tools, bootstrap commands, dotfiles conflicts and sudo |
| `./setup preflight arch os thinkpad` | x86_64 Arch, boot tools, UEFI, Btrfs layout, EFI mount and encrypted root mapping |
| `./setup preflight arch user` | Arch desktop prerequisites, systemd user session, dotfiles and 1Password CLI when SSH keys are missing |
| `./setup preflight debian rpi` | ARM Debian, apt, systemd tools, Python, the pi group, dotfiles and sudo |
| `./setup preflight backups brighid` | macOS, backup executables, GUI session and 1Password CLI when credentials are missing |

The same machine names work as in regular setup. Run as your regular user. Mac and Pi setup checks use `sudo -v`, which can prompt and refresh the sudo timestamp. Arch OS checks use sudo to read the LUKS UUID. Preflight does not install packages, clone dotfiles, read secrets from 1Password, connect to backup repositories or load jobs.

Exit status 0 means the checks passed, with any warnings shown above the success message. Invalid arguments return 2. For a failed prerequisite, fix the first reported problem and rerun the check. Then remove `preflight` to run setup. A successful check cannot guarantee that downloads, repository access or later configuration will succeed.

## Install packages only

Use these commands to apply package list changes on a machine that already has its package managers. Run one command for the intended machine. To check prerequisites first, insert `preflight`, for example `./setup preflight packages arch macbook`. Linux checks may prompt for sudo.

| Command | Behaviour |
| --- | --- |
| `./setup packages macos pyra` or `./setup packages macos mythra` | Run Homebrew Bundle for the personal role |
| `./setup packages macos brighid` | Run Homebrew Bundle for the mini role |
| `./setup packages arch thinkpad` or `./setup packages arch macbook` | Install common, desktop and hardware packages with pacman and yay |
| `./setup packages debian rpi` | Refresh the apt index and install the Pi package list |

Homebrew must already be installed. Bundle can upgrade dependencies. The chosen role applies only to this run and leaves the saved role and computer name alone. Arch requires pacman and yay. Keep the system up to date separately. The command uses the current pacman databases and skips the full OS profile’s system upgrade and edits to pacman and makepkg settings.

Package managers still run their normal hooks. Setup skips bootloader configuration, service setup, dotfiles, shell changes, credentials and preferences. Removing an entry from a list does not request its removal from the machine.

## Check an existing machine

Run `./setup doctor` from your regular login session after setup or when checking for configuration drift. It reports each check and a pass/fail count. It does not use sudo, change settings, load jobs, fetch secrets or run backups.

On macOS it reads LocalHostName. On Arch it checks DMI hardware information for Apple or ThinkPad hardware. ARM Debian uses the Pi profile. To select a profile explicitly, run `./setup doctor` with one of the names below.

| Profiles | Checks |
| --- | --- |
| All | Expected rcm profile and fish login shell |
| `pyra`, `mythra`, `brighid` | Computer names, saved role, Homebrew and Brewfile dependencies |
| `pyra`, `brighid` | Each expected backup LaunchAgent has a plist and is loaded in the user’s GUI session |
| `thinkpad`, `macbook` | Installed Arch packages, enabled system services and active user audio and keyring services |
| `rpi` | Debian packages, enabled and active Pi-hole timer, and a nonempty export archive |

Macs and Arch laptops also check SSH key ownership and permissions and run `mise ls --missing --offline` from the home directory. A loaded job or existing archive does not establish that the latest backup succeeded. See the [backup logs](backups.md#verify-and-troubleshoot) or [Pi export checks](raspberry-pi.md#verify-the-pi-hole-export) to investigate.

Exit status 0 means all checks passed. Status 1 indicates failed checks or an undetected or incompatible machine. Status 2 means invalid arguments. To investigate a failed Brewfile check, run `brew bundle check --no-upgrade --verbose --file macos/Brewfile` from the repository root.

## How setup runs

[`setup`](../setup) selects a script in [profiles](../profiles). Each profile loads [bootstrap.sh](../common/bootstrap.sh), resolves the repository root and runs its steps in order. Most steps are sourced into the same Bash process and depend on variables or functions set by the profile. Run the entry point instead of invoking those files directly.

A failed command can leave earlier changes in place. There is no global dry run or rollback. For unexpected command failures, the profile reports the active stage, source location and exit status on standard error. For example, `Error: Mac configuration failed (profiles/macos.sh:29, exit status 1)` points to the line to inspect. Check the preceding tool output for the cause, then choose the narrowest applicable rerun below.

The shared error handler omits command text and arguments. Tools may still print their own diagnostics. A subshell failure can point to its caller, and Bash 3.2 may report both a failing function and its pipeline. Usage errors and explicit prerequisite checks keep their own messages. Check the [Arch guide](arch.md) before rebooting after a bootloader failure.

## Linux configuration writes

The [Linux installer](../linux/shared/config.sh) stages each file in its destination directory. A rename replaces an existing file only after the write and checks succeed. For networkd and zram defaults, a hard link publishes the file only if the destination is still free. A custom file or symlink created during setup takes precedence.

Arch checks shell syntax for Limine defaults and mkinitcpio, required sections in the supplied network and zram templates, and TOML syntax for greetd using Python. On the Pi, setup checks Python syntax before replacing the exporter and runs `systemd-analyze verify` on the service and timer before installing either unit.

Each file is independent. If a later step fails, earlier replacements remain in place. Syntax checks cannot confirm that a machine will boot or that a service will start. Follow the platform guide before rebooting or retrying.

## Dotfiles and shell

[Dotfiles setup](../common/rcm.sh) clones [tombell/dotfiles](https://github.com/tombell/dotfiles) when `~/.dotfiles` is absent. It leaves an existing checkout at its current revision. Update it yourself before setup if you need newer profiles.

The expected target of `~/.rcrc` is `~/.dotfiles/.rcm/<profile>`. Macs use the lowercase host name, both Arch laptops use `arch`, and the Pi uses `rpi`. If setup reports a conflict, inspect `ls -l ~/.rcrc` and reconcile the existing configuration before retrying. Setup leaves a conflicting file or link alone.

To sync links without repeating machine setup, preview with `lsrc -F`, then run `rcup` on macOS or Arch, or `rcup -K` on the Pi. Full setup also rebuilds the bat theme cache and sets fish as the login shell. Start a new login session to pick up the shell change.

## SSH keys on macOS and Arch

[SSH setup](../common/ssh.sh) reads missing files from the **Personal** SSH key item in the **Personal** 1Password vault. It uses the `private key` and `public key` fields for `~/.ssh/Personal` and `~/.ssh/Personal.pub`. See [1Password sign-in](backups.md#sign-in-to-1password) for terminal access.

Existing files are retained. If only one file exists, check that it belongs to the same key before rerunning. Setup sets the directory mode to 700, the private key to 600 and the public key to 644. A rerun does not rotate an existing pair.

## Validate package lists

Run `python3 -B checks/packages.py` from the repository root, or run [`bin/check`](../bin/check). The [validator](../checks/packages.py) reads the Linux lists before setup removes duplicates. It reports all problems together, including both locations for duplicate entries and pacman/AUR conflicts.

Each Arch machine combines `common`, `desktop` and its own hardware directory. A package can appear in both hardware directories. Keep both `pacman.txt` and `aur.txt` in each directory even when empty. Debian’s `apt.txt` is checked separately.

Use one bare package name per line. Blank lines, surrounding whitespace and `#` comments are allowed. Put package manager options elsewhere. The check runs offline and does not establish whether a package is available in a repository.

## Changing the scripts

Edit the relevant profile to change step order. Package selections live in the [Brewfile](../macos/Brewfile), [Arch lists](../linux/arch/packages) and [Pi list](../linux/debian/packages/apt.txt). Linux lists accept one package per line. The shared reader strips comments and blank lines, trims whitespace and removes duplicates.

Run [`bin/check`](../bin/check) before committing. The [GitHub Actions workflow](../.github/workflows/check.yml) runs the same command on Ubuntu and macOS for pushes and pull requests. It requires Bash, ShellCheck, shfmt, Ruby and Python 3.

Checks cover shell linting and formatting, Ruby syntax in the Brewfile, Python syntax in the Pi-hole exporter, local Markdown links and headings, and setup behaviour. External URLs are skipped.

The behavioural tests use Python 3’s standard library. Run just the tests with `python3 -B -m unittest discover -s tests -v`. Each test gets a temporary home and a restricted command path. The tests exercise shell scripts with stand-ins for external commands and parse generated LaunchAgent files directly. They do not install packages or boot a machine.
