# macOS setup

Install the Command Line Tools with `xcode-select --install` if needed. Wait for installation to finish and check `xcode-select -p`. Full Xcode is optional. The [shell step](../macos/shell.sh) expects fish at `/opt/homebrew/bin/fish`. Check that prefix before using this profile on a Mac with an existing Homebrew installation.

Choose one command. The choice changes the Mac’s name as well as the software it receives.

| Command | Computer name | Brewfile role | Dotfiles profile |
| --- | --- | --- | --- |
| `./setup macos pyra` | Pyra | `personal` | `pyra` |
| `./setup macos mythra` | Mythra | `personal` | `mythra` |
| `./setup macos brighid` | Brighid | `mini` | `brighid` |

## What changes

1. The [profile](../profiles/macos.sh) records the role in `~/.config/laptop/machine` and sets `ComputerName`, `HostName` and `LocalHostName`. These changes happen before dotfiles checks.
2. [Homebrew setup](../macos/homebrew.sh) installs Homebrew if needed and runs the [Brewfile](../macos/Brewfile). Both roles get the shared tools and apps. Personal Macs also get the window manager, hotkey daemon and desktop apps. The mini gets `transmission-cli`.
3. Setup registers fish in `/etc/shells`, changes the login shell and applies [dotfiles and SSH keys](README.md#dotfiles-and-shell). Have 1Password ready for the first run.
4. [macOS defaults](../macos/defaults.sh) applies personal preferences, including hiding desktop widgets, disabling automatic text substitutions and setting the screen saver idle time to zero. Setup restarts Dock and Finder if either exported preference domain changed. It then runs `mise install` if available.

If Homebrew is missing, setup downloads the current installer over HTTPS into a temporary directory. Setup stops if the transfer fails, the file is empty or Bash rejects its syntax. The installer follows upstream HEAD and has no pinned checksum.

## Check or reapply packages

From `~/.laptop`, check the recorded role, local name and bundle after signing in again.

```sh
cat ~/.config/laptop/machine
scutil --get LocalHostName
brew bundle check --file macos/Brewfile
```

To apply package changes alone, run `./setup packages macos pyra` (substitute `mythra` or `brighid` as appropriate). This passes the selected role to Homebrew for the current run. The Brewfile reads `HOMEBREW_LAPTOP_MACHINE` first, then the saved role. If the wrong apps appear, check both values. A full profile rerun also reapplies naming and preferences.

Pyra and Brighid have a separate [backup setup](backups.md). Mythra has no backup profile.
