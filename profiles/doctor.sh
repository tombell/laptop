#!/usr/bin/env bash
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/../common/bootstrap.sh"
setup_laptop_root

usage="./setup doctor [pyra|mythra|brighid|thinkpad|macbook|rpi]"
[[ $# -le 1 ]] || usage_error "$usage"

detect_machine() {
  case "$os" in
  Darwin) scutil --get LocalHostName | tr '[:upper:]' '[:lower:]' ;;
  Linux)
    if [[ -f /etc/arch-release ]]; then
      if grep -qi apple /sys/class/dmi/id/sys_vendor 2>/dev/null; then
        echo macbook
      elif grep -qi thinkpad /sys/class/dmi/id/product_version /sys/class/dmi/id/product_name 2>/dev/null; then
        echo thinkpad
      fi
    elif [[ -f /etc/debian_version ]]; then
      case "$(uname -m)" in
      arm* | aarch64) echo rpi ;;
      esac
    fi
    ;;
  esac
}

passed=0
failed=0
check() {
  local description=$1
  shift
  if ("$@") >/dev/null 2>&1; then
    printf 'PASS  %s\n' "$description"
    passed=$((passed + 1))
  else
    printf 'FAIL  %s\n' "$description"
    failed=$((failed + 1))
  fi
}

# shellcheck disable=SC2329 # Called through check.
file_mode() {
  local mode
  if [[ $os == Darwin ]]; then
    mode=$(stat -f %Lp "$1") || return 1
  else
    mode=$(stat -c %a "$1") || return 1
  fi
  if [[ $2 == 700 ]]; then
    [[ -d $1 ]] || return 1
  else
    [[ -f $1 && -s $1 ]] || return 1
  fi
  [[ -O $1 && $mode == "$2" ]]
}

# shellcheck disable=SC2329 # Called through check.
mise_ready() {
  local missing
  cd "$HOME" || return 1
  missing=$(mise ls --missing --offline) || return 1
  [[ -z $missing ]]
}

check_mac() {
  local job label key
  source "$ROOT_DIR/macos/machine.sh" "$machine"
  for key in ComputerName HostName LocalHostName; do
    check "$key is $computer_name" test "$(scutil --get "$key" 2>/dev/null)" = "$computer_name"
  done
  check "Saved Homebrew role is $role" grep -Fxq "$role" "$HOME/.config/laptop/machine"
  check "Homebrew installed" command -v brew
  check "Brewfile dependencies installed" env HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_LAPTOP_MACHINE="$role" \
    brew bundle check --no-upgrade --file "$ROOT_DIR/macos/Brewfile"
  check "Fish login shell" grep -Fxq 'UserShell: /opt/homebrew/bin/fish' \
    <<<"$(dscl . -read "/Users/$(id -un)" UserShell 2>/dev/null)"

  if [[ $machine != mythra ]]; then
    source "$ROOT_DIR/macos/backup-jobs.sh" "$machine"
    for job in "${jobs[@]}"; do
      label=${job%%|*}
      check "$label LaunchAgent installed" test -f "$HOME/Library/LaunchAgents/$label.plist"
      check "$label LaunchAgent loaded" launchctl print "gui/$(id -u)/$label"
    done
  fi
}

check_linux() {
  local service list package installed missing
  check "Fish login shell" grep -q ':/usr/bin/fish$' <<<"$(getent passwd "$(id -un)" 2>/dev/null)"
  if [[ $machine == rpi ]]; then
    list=$(read_package_list "$ROOT_DIR/linux/debian/packages/apt.txt")
    while read -r package; do
      [[ -n $package ]] || continue
      check "$package installed" test "$(dpkg-query -W -f='${db:Status-Status}' "$package" 2>/dev/null)" = installed
    done <<<"$list"
    check "Pi-hole export timer enabled" systemctl is-enabled rpi-pihole-export.timer
    check "Pi-hole export timer active" systemctl is-active rpi-pihole-export.timer
    check "Pi-hole export archive present" test -s /var/lib/rpi-backup/teleporter.zip
    return
  fi

  list=$(read_package_list "$ROOT_DIR/linux/arch/packages"/{common,desktop,"$machine"}/{pacman,aur}.txt)
  if installed=$(pacman -Qq 2>/dev/null); then
    missing=$(comm -23 <(printf '%s\n' "$list" | sort) <(printf '%s\n' "$installed" | sort))
    check "Arch packages installed" test -z "$missing"
    if [[ -n $missing ]]; then
      printf '      Missing packages: %s\n' "${missing//$'\n'/ }"
    fi
  else
    check "Read installed packages with pacman" false
  fi
  for service in greetd iwd systemd-networkd systemd-resolved bluetooth power-profiles-daemon; do
    check "$service enabled" systemctl is-enabled "$service.service"
  done
  if [[ $machine == macbook ]]; then
    check "T2 fan control enabled" systemctl is-enabled t2fanrd.service
  fi
  for service in pipewire.socket pipewire-pulse.socket wireplumber.service gnome-keyring-daemon.service; do
    check "$service active" systemctl --user is-active "$service"
  done
}

os=$(uname -s)
machine=${1:-}
if [[ $# == 0 ]]; then
  machine=$(detect_machine) || die "Could not detect machine. Specify a profile with $usage"
fi
case "$machine" in
pyra | mythra | brighid)
  [[ $os == Darwin ]] || die "Expected macOS"
  if ! command -v brew >/dev/null && [[ -x /opt/homebrew/bin/brew ]]; then
    export PATH="/opt/homebrew/bin:$PATH"
  fi
  profile=$machine
  ;;
macbook | thinkpad | rpi)
  [[ $os == Linux ]] || die "Expected Linux"
  profile=arch
  [[ $machine != rpi ]] || profile=rpi
  ;;
*)
  [[ $# != 0 ]] || die "Could not detect machine. Specify a profile with $usage"
  usage_error "$usage"
  ;;
esac

log "Checking $machine"
check "Dotfiles profile $profile" test "$HOME/.rcrc" -ef "$HOME/.dotfiles/.rcm/$profile"
if [[ $os == Darwin ]]; then
  check_mac
else
  check_linux
fi
if [[ $machine != rpi ]]; then
  check "SSH directory owned by user, mode 700" file_mode "$HOME/.ssh" 700
  check "Personal private key owned by user, mode 600" file_mode "$HOME/.ssh/Personal" 600
  check "Personal public key owned by user, mode 644" file_mode "$HOME/.ssh/Personal.pub" 644
  check "Mise tools installed" mise_ready
fi

printf '\n%d passed, %d failed\n' "$passed" "$failed"
exit "$((failed > 0))"
