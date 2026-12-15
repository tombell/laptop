# macOS setup

On a new Mac, run `xcode-select --install`. Wait for the Command Line Tools to finish installing, then run `xcode-select -p` to check the path. Full Xcode is optional.

If you already use Homebrew, check its prefix first. The [shell step](../macos/shell.sh) expects fish at `/opt/homebrew/bin/fish`.

Choose the profile that matches the Mac. It sets the computer name and determines which apps Homebrew installs.

| Command | Computer name | Brewfile role | Dotfiles profile |
| --- | --- | --- | --- |
| `./setup macos pyra` | Pyra | `personal` | `pyra` |
| `./setup macos mythra` | Mythra | `personal` | `mythra` |
| `./setup macos brighid` | Brighid | `mini` | `brighid` |

## What changes

1. The [profile](../profiles/macos.sh) saves the role in `~/.config/laptop/machine` and sets `ComputerName`, `HostName` and `LocalHostName`. It does this before checking your dotfiles.
2. [Setup](../macos/homebrew.sh) installs Homebrew if needed and runs the [Brewfile](../macos/Brewfile). Both roles get the shared tools and apps. Personal Macs also get the window manager, hotkey daemon and desktop apps. The mini gets `transmission-cli`.
3. Setup adds fish to `/etc/shells` and makes it your login shell. Have 1Password ready when setup applies your [dotfiles and SSH keys](README.md#dotfiles-and-shell).
4. The [preferences script](../macos/defaults.sh) hides desktop widgets, turns off automatic text substitutions and sets the screen saver idle time to zero. If Dock or Finder preferences change, it restarts both apps.
5. Setup runs `mise install` if mise is available.

For a new Homebrew installation, setup downloads the installer over HTTPS to a temporary directory. It stops if the download fails, the file is empty or Bash finds a syntax error. Setup uses the latest installer on the upstream default branch without a pinned checksum.

## Check or reapply packages

Log out and back in, then run these checks from `~/.laptop`. Compare the role and local name with the table above.

```sh
cat ~/.config/laptop/machine
scutil --get LocalHostName
brew bundle check --file macos/Brewfile
```

To update packages on Pyra, run `./setup packages macos pyra`. Use `mythra` or `brighid` on the other Macs. The command sets the role for that run only.

If Homebrew picks the wrong apps, check `HOMEBREW_LAPTOP_MACHINE` first. The Brewfile uses the saved role only when that variable is unset. A full setup rerun also resets the computer name and preferences.

Pyra and Brighid have a separate [backup setup](backups.md). Mythra has no backup profile.
