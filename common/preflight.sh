#!/usr/bin/env bash
set -euo pipefail

check_commands() {
  local tool
  for tool in "$@"; do
    require_command "$tool" "run this setup profile"
  done
}

check_backup_prerequisites() {
  local entry command
  # The backups profile defines the jobs and credentials for this host.
  # shellcheck disable=SC2154
  for entry in "${jobs[@]}"; do
    command=${entry##*|}
    [[ -x "$HOME/.local/bin/${command%% *}" ]] ||
      die "Missing ${command%% *}. Run ./setup macos $1 first."
  done
  # shellcheck disable=SC2154
  for entry in "${secrets[@]}"; do
    if [[ ! -s "$HOME/${entry#*|}" ]]; then
      require_command op "install missing backup credentials"
      break
    fi
  done
  launchctl print "gui/$(id -u)" >/dev/null 2>&1 ||
    die "Log in to the Mac's desktop before loading LaunchAgents"
}

check_prerequisites() {
  local target=$1 machine=${2:-} os arch
  log "Checking prerequisites for $*"
  require_regular_user "setup"
  os=$(uname -s)
  arch=$(uname -m)

  case "$target" in
  macos | backups | macos-packages)
    [[ $os == Darwin ]] || die "This profile requires macOS"
    if ! command -v brew >/dev/null && [[ -x /opt/homebrew/bin/brew ]]; then
      export PATH="/opt/homebrew/bin:$PATH"
    fi
    ;;
  arch-os | arch-user | arch-packages)
    [[ $os == Linux && -f /etc/arch-release && $arch == x86_64 ]] ||
      die "This profile requires x86_64 Arch Linux"
    ;;
  rpi | debian-packages)
    [[ $os == Linux && -f /etc/debian_version ]] || die "Expected a Debian-based system"
    case "$arch" in
    arm* | aarch64) ;;
    *) die "Expected an ARM Raspberry Pi" ;;
    esac
    ;;
  esac

  source "$ROOT_DIR/common/rcm.sh"
  case "$target" in
  macos-packages)
    check_commands brew
    return
    ;;
  arch-packages)
    check_commands pacman yay
    read_package_list "$ROOT_DIR/linux/arch/packages"/{common,desktop,"$machine"}/{pacman,aur}.txt >/dev/null
    ;;
  debian-packages)
    check_commands apt-get
    read_package_list "$ROOT_DIR/linux/debian/packages/apt.txt" >/dev/null
    ;;
  macos)
    check_commands xcode-select curl git scutil dscl chsh
    xcode-select -p >/dev/null 2>&1 || die "Install Command Line Tools with xcode-select --install"
    if [[ $arch != arm64 && ! -x /opt/homebrew/bin/fish ]]; then
      warn "Verify the Homebrew prefix. Setup expects /opt/homebrew/bin/fish"
    fi
    check_dotfiles "$machine"
    ;;
  backups)
    check_commands restic launchctl plutil ssh ssh-keygen ssh-keyscan
    check_backup_prerequisites "$machine"
    return
    ;;
  arch-os)
    check_commands sudo pacman findmnt lsblk cryptsetup systemctl
    source "$ROOT_DIR/linux/arch/bootloader.sh"
    prepare_bootloader "$machine"
    return
    ;;
  arch-user)
    check_commands systemctl git rcup bat fish chsh
    systemctl --user show-environment >/dev/null || die "Log in to a running systemd user session"
    check_dotfiles arch
    if [[ ! -e "$HOME/.ssh/Personal" || ! -e "$HOME/.ssh/Personal.pub" ]]; then
      require_command op "retrieve the SSH key"
    fi
    return
    ;;
  rpi)
    check_commands apt-get systemctl systemd-analyze getent python3
    getent group pi >/dev/null || die "The Pi backup directory requires the pi group"
    [[ -x /usr/bin/pihole-FTL ]] || warn "Install Pi-hole before the first scheduled export"
    check_dotfiles rpi
    ;;
  esac

  check_commands sudo
  sudo -v || die "Could not validate sudo access"
}
