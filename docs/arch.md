# Arch Linux setup

For a fresh disk or an unbootable system, start with [Arch installation and recovery](arch-recovery.md).

Use an installed Arch system with a regular sudo user. Run the OS profile once for the hardware, then the user profile from a logged-in session **before rebooting**. For routine desktop changes, skip straight to [user setup](#user-setup).

## Check the disk layout first

The [bootloader checks](../linux/arch/bootloader.sh) expect an existing encrypted installation. Setup does not partition disks, create the LUKS volume or migrate filesystems.

```sh
uname -m
test -d /sys/firmware/efi && echo UEFI
findmnt -no SOURCE,FSTYPE,FSROOT /
findmnt -no SOURCE,FSTYPE,FSROOT --target /home
findmnt -no SOURCE,FSTYPE --mountpoint /boot
lsblk -o NAME,TYPE,FSTYPE,MOUNTPOINTS
```

- Boot in x86_64 UEFI mode. Mount the FAT EFI system partition at `/boot`.
- Mount Btrfs subvolume `@` at `/`. The root device must be a direct LUKS mapping with one backing device, without LVM between the mapping and the filesystem.
- Use a separate Btrfs subvolume for `/home`, nested or mounted. For a nested subvolume, confirm with `sudo btrfs subvolume show /home`.

Review the current boot configuration and keep recovery media available. Setup writes `/etc/default/limine`, updates `/boot/limine.conf` and installs a fallback EFI loader. It also configures **automatic Hyprland login for the user running setup**.

## OS setup

Choose the command matching the hardware. Ensure your configured repositories can supply the [machine packages](../linux/arch/packages), particularly the T2 packages. The profile uses your existing pacman repositories.

| Command | Kernel | Hardware configuration |
| --- | --- | --- |
| `./setup arch os thinkpad` | `linux` | [AMD graphics modules and watchdog blacklist](../linux/thinkpad/bootloader.sh) |
| `./setup arch os macbook` | `linux-t2` | [T2 and Apple input modules, IOMMU and power parameters](../linux/macbook/bootloader.sh), fan control |

The [OS profile](../profiles/arch/os.sh) runs these steps in order.

1. Check the mounts and resolve the root LUKS UUID before changing packages.
2. Update Arch, configure makepkg, install build dependencies and build yay if missing. Combine the common, desktop and hardware lists for pacman, then for the AUR.
3. Resolve the UUID again, write Limine defaults and mkinitcpio modules and hooks, then merge the managed menu settings. Check the selected kernel, installed kernels and fallback entries for the expected encrypted root parameters before building entries and installing Limine.
4. Create missing Snapper configurations for root and home, then apply the [snapshot settings](../linux/arch/snapshots.sh).
5. Configure networking, zram, Bluetooth, power profiles, hardware services and [greetd](../linux/arch/login-manager.sh). The initial session starts Hyprland through uwsm. The fallback prompt uses fish.

[Network setup](../linux/arch/network.sh) preserves custom networkd definitions it detects, but still enables iwd, networkd and resolved and points `/etc/resolv.conf` at the resolved stub. Plan for connectivity changes if running remotely. [Zram setup](../linux/arch/zram.sh) preserves existing generator settings. The supplied default uses half of RAM up to 4 GiB.

## User setup

Run this as the intended desktop user in a session with a running systemd user manager.

```sh
systemctl --user show-environment >/dev/null
./setup arch user
```

The [user profile](../profiles/arch/user.sh) applies the `arch` dotfiles, configures GNOME Keyring, installs the custom Iosevka font, applies GTK settings and enables PipeWire and WirePlumber. It then sets up [SSH keys](README.md#ssh-keys-on-macos-and-arch), fish and mise. If the session check fails, log in locally as the user and retry.

### Updating the custom font

[Font setup](../linux/shared/fonts.sh) checks the downloaded ZIP against `FONT_SHA256` before extraction. When updating `FONT_VERSION`, copy the matching ZIP digest from the [custom Homebrew cask](https://github.com/tombell/homebrew-formulae/blob/HEAD/Casks/font-iosevka-custom.rb) for that release. Update both values together. If verification fails, check the release and archive before retrying. A matching installed version skips the download.

## Verify and rerun

```sh
sudo snapper list-configs
systemctl is-enabled greetd iwd systemd-networkd systemd-resolved
systemctl --user is-active pipewire.socket pipewire-pulse.socket wireplumber.service
```

Expect root and home Snapper configurations, enabled system services and active user audio units. On the MacBook also check `systemctl is-enabled t2fanrd`.

If boot configuration fails, **resolve it before rebooting**. Inspect `/etc/default/limine` and use `limine-entry-tool --get-cmdline linux` and `limine-entry-tool --get-cmdline linux-fallback` (substitute `linux-t2` and `linux-t2-fallback` on the MacBook). Check the entry named in the error too. Expect `rd.luks.name=<LUKS UUID>=root` and `root=/dev/mapper/root`. Resolve conflicting overrides or legacy `cryptdevice=` and `cryptkey=` parameters, then rerun the matching OS profile. User setup alone cannot repair boot entries.
