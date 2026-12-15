# Arch Linux setup

For a fresh disk or an unbootable system, start with [Arch installation and recovery](arch-recovery.md).

Log in to Arch as a regular user with sudo access. Run the OS profile for your laptop, then **run the user profile before rebooting**. For desktop changes, go straight to [user setup](#user-setup).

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

Choose the command for your laptop. Setup uses the repositories you already have in pacman. Check that they carry the [packages for your machine](../linux/arch/packages), especially the T2 packages.

| Command | Kernel | Hardware configuration |
| --- | --- | --- |
| `./setup arch os thinkpad` | `linux` | [AMD graphics modules and watchdog blacklist](../linux/thinkpad/bootloader.sh) |
| `./setup arch os macbook` | `linux-t2` | [T2 and Apple input modules, IOMMU and power parameters](../linux/macbook/bootloader.sh), fan control |

The [OS profile](../profiles/arch/os.sh) runs these steps in order.

1. Check the mounts and resolve the root LUKS UUID before changing packages.
2. Update Arch and configure makepkg. Build yay if it's missing. Install packages from the common, desktop and hardware lists with pacman first and then yay.
3. Read the LUKS UUID again. Write the Limine defaults and mkinitcpio configuration, then merge the menu settings. Check the encrypted root parameters for the selected kernel, all installed kernels and their fallback entries. Build the entries and install Limine.
4. Create missing Snapper configurations for root and home, then apply the [snapshot settings](../linux/arch/snapshots.sh).
5. Configure networking, zram, Bluetooth, power profiles, hardware services and [greetd](../linux/arch/login-manager.sh). The initial session starts Hyprland through uwsm. The fallback prompt uses fish.

If you're connected over SSH, plan for a possible disconnect. [Network setup](../linux/arch/network.sh) keeps custom networkd definitions it finds. It still enables iwd, networkd and resolved and points `/etc/resolv.conf` at the resolved stub.

[Zram setup](../linux/arch/zram.sh) keeps existing generator settings. The default uses half of RAM, up to 4 GiB.

## User setup

Run this as the intended desktop user in a session with a running systemd user manager.

```sh
systemctl --user show-environment >/dev/null
./setup arch user
```

If the session check fails, log in locally as the desktop user and retry.

The [user profile](../profiles/arch/user.sh) applies the `arch` dotfiles and configures GNOME Keyring. It installs the custom Iosevka font, applies GTK settings and enables PipeWire and WirePlumber. It then sets up [SSH keys](README.md#ssh-keys-on-macos-and-arch), fish and mise.

### Updating the custom font

[Font setup](../linux/shared/fonts.sh) skips the download if the installed version matches. Otherwise it checks the ZIP against `FONT_SHA256` before extraction.

Update `FONT_VERSION` and `FONT_SHA256` together. Copy the ZIP digest for that release from the [custom Homebrew cask](https://github.com/tombell/homebrew-formulae/blob/HEAD/Casks/font-iosevka-custom.rb). If verification fails, check the release and archive before retrying.

## Verify and rerun

```sh
sudo snapper list-configs
systemctl is-enabled greetd iwd systemd-networkd systemd-resolved
systemctl --user is-active pipewire.socket pipewire-pulse.socket wireplumber.service
```

Expect root and home Snapper configurations, enabled system services and active user audio units. On the MacBook also check `systemctl is-enabled t2fanrd`.

**Fix boot errors before rebooting.** User setup can't repair boot entries.

1. Inspect `/etc/default/limine` and the entry named in the error.
2. Run `limine-entry-tool --get-cmdline linux` and `limine-entry-tool --get-cmdline linux-fallback`. On the MacBook, use `linux-t2` and `linux-t2-fallback` instead.
3. Check for `rd.luks.name=<LUKS UUID>=root` and `root=/dev/mapper/root`. Resolve conflicting overrides and remove any legacy `cryptdevice=` or `cryptkey=` parameters.
4. Rerun the OS profile for your laptop.
