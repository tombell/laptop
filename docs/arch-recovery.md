# Arch installation and recovery

For the AMD ThinkPad and Intel T2 MacBook Air. The [Arch setup guide](arch.md) covers the scripts once Arch is running. This guide covers the steps before setup and the way back in if boot fails.

| Situation | Start here |
| --- | --- |
| New installation | [Prepare the disk](#prepare-the-disk) |
| First restart after setup | [Verify the first boot](#verify-the-first-boot) |
| No boot entry, failed unlock or broken kernel | [Choose a recovery path](#choose-a-recovery-path) |
| Need one old file or a previous system state | [Restore from Snapper](#restore-from-snapper) |

## Prepare the disk

Back up the machine and verify that you can read the backup from another system. Keep a bootable USB, the LUKS passphrase and a copy of the EFI partition off the laptop. Use the [Arch installation guide](https://wiki.archlinux.org/title/Installation_guide) for the base install. Run live-media commands below as root in Bash. Stop at any unexpected result.

**T2 MacBook Air.** Follow the [T2 pre-install guide](https://wiki.t2linux.org/guides/preinstall/) to allocate Linux space in Disk Utility, configure external boot in macOS Recovery and prepare T2-compatible media. Hold Option at startup to select the USB. Test the keyboard and network before changing partitions. Keep a USB keyboard and wired networking available. Preserve macOS, Recovery and the existing Apple EFI files.

Use the [T2 Arch instructions](https://wiki.t2linux.org/distributions/arch/installation/) to configure the package repository in both the live environment and the installed system. Arrange [Broadcom firmware](https://wiki.t2linux.org/guides/wifi-bluetooth/) before relying on Wi-Fi. Check availability of the [exact package names](../linux/arch/packages/macbook/pacman.txt) with `pacman -Si linux-t2 apple-bcm-firmware apple-t2-audio-config t2fanrd`. If the repository offers a firmware fetcher instead, resolve that difference before running the OS profile.

### Target layout

Boot the USB in UEFI mode and identify partitions by model, size, filesystem and UUID.

```sh
test -d /sys/firmware/efi && echo UEFI
lsblk -o NAME,MODEL,SIZE,FSTYPE,UUID,PARTUUID,MOUNTPOINTS
blkid
```

| Layer | What the scripts expect |
| --- | --- |
| EFI system partition (ESP) | FAT mounted at `/boot`, with room for the unified kernel images (UKIs) and any existing loaders |
| Linux partition | One [LUKS container](https://wiki.archlinux.org/title/Dm-crypt/Encrypting_an_entire_system) opened directly as `/dev/mapper/root` |
| Inside the mapping | Btrfs with subvolume `@` mounted at `/` |
| Home | A separate Btrfs subvolume. The examples use a sibling named `@home` mounted at `/home` |

For a **new installation only**, use the Arch guides to partition the available space, create LUKS on the new Linux partition, open it as `root` and create Btrfs inside the mapping. Format only newly allocated filesystems. **Never format a shared ESP or an existing volume during recovery.** Inspect the available ESP space before committing to this layout. The [Limine settings](../linux/arch/limine-defaults.conf) assume the whole ESP is mounted at `/boot`.

On a fresh, empty Btrfs filesystem with `/mnt` unused, create the two siblings. Replace the ESP placeholder with the FAT filesystem UUID shown by `lsblk`.

```sh
ESP=/dev/disk/by-uuid/REPLACE_WITH_FAT_UUID
mount -o subvolid=5 /dev/mapper/root /mnt
btrfs subvolume create /mnt/@
btrfs subvolume create /mnt/@home
umount /mnt
mount -o subvol=@ /dev/mapper/root /mnt
mount --mkdir -o subvol=@home /dev/mapper/root /mnt/home
mount --mkdir "$ESP" /mnt/boot
findmnt -R /mnt
df -h /mnt/boot
```

Leave `.snapshots` creation to [Snapper setup](../linux/arch/snapshots.sh). After installing the base packages, review `genfstab -U /mnt` before saving entries to `/mnt/etc/fstab` once. Keep the named subvolume paths and remove any fixed `subvolid=` options for them. A restored snapshot gets a new ID. Verify the FAT UUID maps to `/boot`.

### Get to the first login

Finish the Arch installation, including locale, clock, networking, a regular user with sudo access, Git, Btrfs tools, cryptsetup and a working encrypted boot path. Use `linux` and AMD microcode on the ThinkPad or `linux-t2` and Intel microcode on the MacBook. The T2 keyboard must work in the initramfs to enter the passphrase. See the [T2 modules](../linux/macbook/bootloader.sh) and [shared hooks](../linux/arch/bootloader.sh).

The first boot needs a loader and initramfs supplied by the base installation. The laptop scripts run later. Keep the original loader available until you have tested Limine. Back up any existing `EFI/BOOT/BOOTX64.EFI` before setup replaces the fallback loader.

Boot the installed system, log in as the intended desktop user and [clone the repository](../README.md#get-started). From `~/.laptop`, choose one machine. Substitute `macbook` for `thinkpad` on the T2.

```sh
./setup preflight arch os thinkpad
./setup arch os thinkpad
./setup preflight arch user
./setup arch user
```

Check each command succeeded before continuing. Use a real login session for the user phase. The [OS profile](../profiles/arch/os.sh) configures automatic Hyprland login for the invoking user. Complete the [pre-reboot checks](arch.md#verify-and-rerun) while the current system is still available.

## Verify the first boot

Boot the normal Limine entry. Confirm the encrypted volume unlocks and the intended desktop starts. From a terminal run the following.

```sh
uname -r
cat /proc/cmdline
findmnt -no SOURCE,FSROOT /
findmnt -no SOURCE,FSROOT --target /home
findmnt --mountpoint /boot
systemctl --failed
sudo snapper list-configs
~/.laptop/setup doctor
```

Expect `/@` for root, a distinct home subvolume, the FAT ESP and both Snapper configurations. Check Wi-Fi, sound and suspend. On the T2 also check the built-in keyboard, trackpad and `systemctl status t2fanrd`. Keep the USB until a second boot works without it.

## Choose a recovery path

| Symptom | First action |
| --- | --- |
| Update failed while the installed system is running | Stay logged in. Check `findmnt --mountpoint /boot`, `df -h /boot` and `/var/log/pacman.log` before rebuilding. |
| Firmware cannot find Limine | Boot the USB in UEFI mode, verify the ESP and inspect `efibootmgr -v`. Repair the loader only if needed. |
| Limine starts but the kernel fails | Try another known-good entry or a fallback initramfs if listed. A fallback image can use the same kernel. |
| No unlock prompt or root cannot be found | Check the LUKS UUID, mapping, subvolume and initramfs hooks. Try a USB keyboard on the T2. |
| Unlock works but the desktop fails | Switch to a text console and check `journalctl -b -u greetd` and `systemctl --user --failed` before changing boot files. |

### Mount the installed system

From the live USB repeat the disk identification checks above. Use the **outer crypto_LUKS UUID** for `LUKS`, and the FAT UUID for `ESP`. Confirm `/mnt` and the mapper name `root` are unused. These commands assume an intact filesystem and a closed mapping. If you see I/O errors or suspect disk damage, stop and preserve the disk before attempting repairs.

```sh
LUKS=/dev/disk/by-uuid/REPLACE_WITH_LUKS_UUID
ESP=/dev/disk/by-uuid/REPLACE_WITH_FAT_UUID
cryptsetup luksUUID "$LUKS"
cryptsetup open "$LUKS" root
mount -o subvolid=5 /dev/mapper/root /mnt
btrfs subvolume list /mnt
cat /mnt/@/etc/fstab
```

For a [whole-root snapshot restore](#restore-the-root-subvolume), stay at this top-level mount. For a boot repair, switch to the installed root below. Mount any other required subvolumes according to its fstab. Omit the `@home` mount if home is nested inside `@`.

```sh
umount /mnt
mount -o subvol=@ /dev/mapper/root /mnt
mount -o subvol=@home /dev/mapper/root /mnt/home
mount "$ESP" /mnt/boot
findmnt -R /mnt
df -h /mnt/boot
arch-chroot /mnt
```

### Repair the kernel and loader

Inside the chroot, or as root on the running installation, inspect the target kernel. Set `kernel=linux-t2` on the MacBook. The live USB’s `uname -r` and `/proc/cmdline` describe the rescue system.

```sh
kernel=linux
pacman -Q "$kernel" limine limine-tool mkinitcpio
ls /usr/lib/modules/*/pkgbase
cat /etc/default/limine
cat /etc/mkinitcpio.conf.d/*-encryption.conf
limine-entry-tool --get-cmdline "$kernel"
limine-entry-tool --get-cmdline "$kernel-fallback"
```

Compare the effective options with `rd.luks.name=<outer LUKS UUID>=root`, `root=/dev/mapper/root` and `rootflags=subvol=@`. Check for conflicting overrides. The hooks must include `systemd` and `sd-encrypt`. Compare modules against the [ThinkPad](../linux/thinkpad/bootloader.sh) or [T2](../linux/macbook/bootloader.sh) profile.

If a kernel package is incomplete, restore a consistent package set before rebuilding. With working repositories, `pacman -Syu "$kernel"` performs a full upgrade and reinstalls the selected kernel. If the new kernel itself caused the regression, consult [Arch package downgrades](https://wiki.archlinux.org/title/Downgrading_packages) for restoring matching cached packages or use a known-good root snapshot. Avoid immediately upgrading back to the broken release.

Once the package set and parameters agree, run `limine-mkinitcpio`. Inspect `/boot/limine.conf` and verify the referenced images exist on the mounted ESP. Only if the EFI loader also needs repair, run `limine-install --fallback` after preserving any other loader at `/boot/EFI/BOOT/BOOTX64.EFI`. This EFI fallback path is independent of a kernel’s fallback initramfs. See [limine-tool](https://github.com/CatOS-dev/limine-tool) for both operations.

If any command fails, keep the recovery environment open. After successful repair from live media, leave the chroot with `exit`, then run the following from the USB.

```sh
umount -R /mnt
cryptsetup close root
```

Reboot only after both commands succeed. Repeat the [first-boot checks](#verify-the-first-boot).

## Restore from Snapper

[Setup](../linux/arch/snapshots.sh) configures root and home independently and disables timeline creation. Inspect actual snapshots before relying on them. The scripts do not install a Limine snapshot synchronisation service. A missing snapshot menu does not imply that snapshots are absent.

### Recover one file

On the running system, list the relevant configuration and compare a chosen snapshot with the current state. Replace `42` with a real root snapshot number. In Snapper comparisons, `0` means the current state.

```sh
sudo snapper -c root list
sudo snapper -c root status 42..0
sudo snapper -c root diff 42..0 /etc/greetd/config.toml
```

If that is the file you intend to revert, save the current copy first, then run `sudo snapper -c root undochange 42..0 /etc/greetd/config.toml`. For personal files use `sudo snapper -c home list` and inspect the corresponding file under `/home/.snapshots/<number>/snapshot/`. Copy it to a separate location for comparison. See the [Snapper manual](https://man.archlinux.org/man/snapper.8.en) for selective restoration.

### Restore the root subvolume

The kernel selects `subvol=@` explicitly. Changing the Btrfs default alone will not switch root. A [Btrfs snapshot](https://btrfs.readthedocs.io/en/latest/btrfs-subvolume.html) excludes nested subvolumes and the ESP. Restoring an old root therefore also requires checking home, snapshot storage and the boot images.

These steps assume the sibling `@home` layout above, Snapper storage nested at `@/.snapshots` and no other nested data subvolumes. If home is nested, or you mount separate subvolumes for package data, logs or snapshots, **stop here** and plan their mounts separately using the [Arch Snapper guide](https://wiki.archlinux.org/title/Snapper). A root switch can otherwise hide those directories.

1. From live media, follow [Mount the installed system](#mount-the-installed-system) through the top-level mount only. Check free space, the snapshot list and the selected snapshot’s fstab. Confirm the snapshot predates the failure and contains the expected kernel and Limine tools.

   ```sh
   btrfs filesystem usage /mnt
   btrfs subvolume list /mnt
   ls /mnt/@/.snapshots
   read -r -p "Root snapshot number: " number
   snapshot="/mnt/@/.snapshots/${number:?Snapshot number required}/snapshot"
   btrfs subvolume show "$snapshot"
   cat "$snapshot/etc/fstab"
   ls "$snapshot/usr/lib/modules"
   ```

2. Confirm `/mnt/@restored` and `/mnt/@previous` do not exist. Make a writable clone. Inspect its mount points and ensure fstab selects `@` by name without an old subvolume ID.

   ```sh
   btrfs subvolume snapshot "$snapshot" /mnt/@restored
   btrfs property get /mnt/@restored ro
   ls -la /mnt/@restored/{boot,home,.snapshots}
   ```

3. Expect `ro=false`. The clone’s `.snapshots` must be an empty placeholder. Keep the previous root and move the original snapshot store into the replacement. Run each command separately and stop if any fails. If the second rename fails, move `@previous` back to `@` before continuing.

   ```sh
   rmdir /mnt/@restored/.snapshots
   mv --no-copy -T /mnt/@ /mnt/@previous
   mv --no-copy -T /mnt/@restored /mnt/@
   mv --no-copy -T /mnt/@previous/.snapshots /mnt/@/.snapshots
   btrfs subvolume list /mnt
   ```

4. Verify `@/.snapshots` contains the original history and `@home` is intact. If the snapshot store move fails, it remains under `@previous`. Resolve that before booting. Resume [mounting the installed root](#mount-the-installed-system) at `umount /mnt`, enter the chroot and [rebuild the kernel images](#repair-the-kernel-and-loader) for the restored packages. The ESP still contains the previous boot files.

**To undo the switch**, return to the live USB with only the Btrfs top level mounted at `/mnt`. Verify the locations of both roots and the snapshot store. If the store moved, move it back to `@previous/.snapshots` with `mv --no-copy -T` before renaming the roots. Rename the unsuccessful `@` to an unused name, then rename `@previous` to `@`. Verify the mounts and rebuild the boot images for that root again.

Keep `@previous` until boot, user data and both `snapper -c root list` and `snapper -c home list` have been verified. Snapshots on the same disk cannot replace an external backup.
