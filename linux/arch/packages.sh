#!/usr/bin/env bash
set -euo pipefail

package_dir="$ROOT_DIR/linux/arch/packages"
package_profile="${ARCH_PACKAGE_PROFILE:-thinkpad}"

case "$package_profile" in
thinkpad | macbook) ;;
*)
  die "Unknown Arch package profile: $package_profile"
  ;;
esac

pacman_list=$(read_package_list "$package_dir/common/pacman.txt" "$package_dir/desktop/pacman.txt" "$package_dir/$package_profile/pacman.txt")
pacman_packages=()
if [[ -n "$pacman_list" ]]; then
  mapfile -t pacman_packages <<<"$pacman_list"
fi

if ((${#pacman_packages[@]})); then
  log "Installing pacman packages"
  sudo pacman -S --noconfirm --needed "${pacman_packages[@]}"
fi

aur_list=$(read_package_list "$package_dir/common/aur.txt" "$package_dir/desktop/aur.txt" "$package_dir/$package_profile/aur.txt")
aur_packages=()
if [[ -n "$aur_list" ]]; then
  mapfile -t aur_packages <<<"$aur_list"
  require_command yay "install AUR packages"
fi

if ((${#aur_packages[@]})); then
  log "Installing AUR packages"
  yay -S --needed --removemake "${aur_packages[@]}"
fi
