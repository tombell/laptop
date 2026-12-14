#!/usr/bin/env bash
set -euo pipefail

# Supply a complete file or here-string on stdin. A pipeline could fail after
# its consumer has already published a partial file.
install_config() (
  local dest=$1 policy=${2:-replace} mode=0644
  case "$policy" in
  create | replace) ;;
  executable) mode=0700 ;;
  *) die "Unknown install policy: $policy" ;;
  esac

  sudo mkdir -p "${dest%/*}" || return
  staged=$(sudo mktemp "${dest%/*}/.laptop.XXXXXXXX") || return
  trap 'sudo rm -f -- "$staged"' EXIT
  sudo tee "$staged" >/dev/null || return
  sudo test -s "$staged" || die "Refusing to install an empty file at $dest"

  case "$dest" in
  /etc/default/limine | /etc/mkinitcpio.conf.d/*.conf)
    sudo bash -n "$staged" || return
    ;;
  */zram-generator.conf)
    sudo grep -Fxq '[zram0]' "$staged" || die "Missing zram0 configuration"
    ;;
  */disable-zswap.conf)
    sudo grep -Fxq '[Service]' "$staged" || die "Missing service section in $dest"
    ;;
  *.network)
    if ! sudo grep -Fxq '[Match]' "$staged" || ! sudo grep -Fxq '[Network]' "$staged"; then
      die "Missing network sections in $dest"
    fi
    ;;
  esac

  # The EFI partition uses mount-wide FAT permissions.
  if [[ $dest != /boot/* ]]; then
    sudo chmod "$mode" "$staged" || return
  fi
  if [[ $policy == create ]]; then
    # Publish without replacing a file or symlink created after the initial scan.
    sudo ln -T -- "$staged" "$dest" || sudo test -e "$dest" || sudo test -L "$dest"
  else
    sudo mv -T -- "$staged" "$dest"
  fi
)
