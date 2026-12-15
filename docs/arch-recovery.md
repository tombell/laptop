# Arch installation and recovery

Use this guide to prepare an AMD ThinkPad or Intel T2 MacBook Air, or to recover one that won't boot. Once Arch runs, follow the [Arch setup guide](arch.md).

| Situation | Start here |
| --- | --- |
| New installation | [Prepare the disk](#prepare-the-disk) |
| First restart after setup | [Verify the first boot](#verify-the-first-boot) |
| No boot entry, failed unlock or broken kernel | [Choose a recovery path](#choose-a-recovery-path) |
| Need one old file or a previous system state | [Restore from Snapper](#restore-from-snapper) |

## Prepare the disk

Back up the laptop. Check that you can read the backup on another machine. Keep a bootable USB drive, the LUKS passphrase and a copy of the EFI partition somewhere you can reach if the laptop won't boot.

Follow the [Arch installation guide](https://wiki.archlinux.org/title/Installation_guide) for the base system. Run the live USB commands as root in Bash. Stop if a command gives an unexpected result.

### Prepare the T2 MacBook Air

Follow the [T2 pre-install guide](https://wiki.t2linux.org/guides/preinstall/) to prepare a compatible USB drive and allow external boot in macOS Recovery. Hold Option at startup to select the drive. Test the keyboard and network before you change any partitions. Keep a USB keyboard and a wired connection handy.

Use Disk Utility to make room for Linux. Preserve macOS, Recovery and the Apple EFI files.

Follow the [T2 Arch instructions](https://wiki.t2linux.org/distributions/arch/installation/) to add the package repository to both the live environment and the installed system. Set up [Broadcom firmware](https://wiki.t2linux.org/guides/wifi-bluetooth/) before you rely on Wi-Fi.

Run `pacman -Si linux-t2 apple-bcm-firmware apple-t2-audio-config t2fanrd` to check the [packages the profile requests](../linux/arch/packages/macbook/pacman.txt). If the repository offers a firmware fetcher instead of `apple-bcm-firmware`, resolve the mismatch before you run the OS profile.

### Target layout

Boot the USB in UEFI mode. Use the model, size, filesystem and UUID to identify each partition. In the commands below, `ESP` refers to the EFI system partition.

```sh
test -d /sys/firmware/efi && echo UEFI
lsblk -o NAME,MODEL,SIZE,FSTYPE,UUID,PARTUUID,MOUNTPOINTS
blkid
```

| Layer | What the scripts expect |
| --- | --- |
| EFI system partition | FAT mounted at `/boot`, with room for the unified kernel images and any existing loaders |
| Linux partition | One [LUKS container](https://wiki.archlinux.org/title/Dm-crypt/Encrypting_an_entire_system) opened directly as `/dev/mapper/root` |
| Inside the mapping | Btrfs with subvolume `@` mounted at `/` |
| Home | A separate Btrfs subvolume. The examples use a sibling named `@home` mounted at `/home` |

**Never format a shared EFI system partition or an existing volume during recovery.** The [Limine settings](../linux/arch/limine-defaults.conf) expect the entire EFI system partition at `/boot`. Check that it has enough free space for the kernel images.

For a new installation, follow the Arch guides to partition the free space. Create a LUKS container on the new Linux partition. Open it as `root` and create Btrfs inside the mapping. Format only the new filesystems.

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

Let [Snapper setup](../linux/arch/snapshots.sh) create `.snapshots`. After you install the base packages, review the output of `genfstab -U /mnt`. Save the entries to `/mnt/etc/fstab` once.

Keep the subvolume names and remove fixed `subvolid=` options for those mounts. A restored snapshot gets a new ID. Check that the FAT UUID maps to `/boot`.

### Get to the first login

Set the locale and clock, configure networking and create a regular user with sudo access. Install Git, Btrfs tools and cryptsetup. Use `linux` and AMD microcode on the ThinkPad or `linux-t2` and Intel microcode on the MacBook.

Set up encrypted boot before you restart. On the T2, the initramfs must load the keyboard drivers so you can enter the passphrase. Check the [T2 modules](../linux/macbook/bootloader.sh) and [shared hooks](../linux/arch/bootloader.sh).

The base installation must supply the loader and initramfs for the first boot. Keep that loader until you've tested Limine. Back up any existing `EFI/BOOT/BOOTX64.EFI` before setup replaces the fallback loader.

Boot the installed system, log in as the intended desktop user and [clone the repository](../README.md#get-started). From `~/.laptop`, choose one machine. Substitute `macbook` for `thinkpad` on the T2.

```sh
./setup preflight arch os thinkpad
./setup arch os thinkpad
./setup preflight arch user
./setup arch user
```

Wait for each command to succeed before you run the next. Run the user steps in a login session. The [OS profile](../profiles/arch/os.sh) logs the user who runs it into Hyprland automatically at boot. Complete the [pre-reboot checks](arch.md#verify-and-rerun) before you restart.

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

Boot the live USB and repeat the disk checks above. Set `LUKS` to the device with the **outer crypto_LUKS UUID** and `ESP` to the device with the FAT UUID. Check that `/mnt` and the mapper name `root` are free and that the mapping is closed.

These steps assume the filesystem is intact. If you see I/O errors or suspect disk damage, stop and preserve the disk before attempting repairs.

```sh
LUKS=/dev/disk/by-uuid/REPLACE_WITH_LUKS_UUID
ESP=/dev/disk/by-uuid/REPLACE_WITH_FAT_UUID
cryptsetup luksUUID "$LUKS"
cryptsetup open "$LUKS" root
mount -o subvolid=5 /dev/mapper/root /mnt
btrfs subvolume list /mnt
cat /mnt/@/etc/fstab
```

**For a [whole-root snapshot restore](#restore-the-root-subvolume), stop at the top-level mount.**

For a boot repair, switch to the installed root below. Skip the `@home` mount if home sits inside `@`. Mount any other required subvolumes according to the installed system's fstab before you enter the chroot.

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

Run these checks inside the chroot or as root on the installed system. On the MacBook, replace the first line with `kernel=linux-t2`. When you boot from USB, `uname -r` and `/proc/cmdline` describe the rescue system.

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

If a package installation failed, restore a consistent set of packages before you rebuild. With working repositories, `pacman -Syu "$kernel"` upgrades the whole system and reinstalls the selected kernel.

If the new kernel caused the failure, use a root snapshot that predates the update or follow [Arch package downgrades](https://wiki.archlinux.org/title/Downgrading_packages) to restore matching cached packages. Hold off on upgrading back to the broken release.

Once the packages and boot parameters agree, run `limine-mkinitcpio`. Check that each image listed in `/boot/limine.conf` exists on the mounted ESP.

Run `limine-install --fallback` only if the EFI loader needs repair. Back up any other loader at `/boot/EFI/BOOT/BOOTX64.EFI` first. The firmware uses this fallback path to find a loader. The kernel's fallback initramfs is a separate image. See [limine-tool](https://github.com/CatOS-dev/limine-tool) for both operations.

If any command fails, keep the recovery environment open. After successful repair from live media, leave the chroot with `exit`, then run the following from the USB.

```sh
umount -R /mnt
cryptsetup close root
```

Reboot only after both commands succeed. Repeat the [first-boot checks](#verify-the-first-boot).

## Restore from Snapper

[Setup](../linux/arch/snapshots.sh) configures root and home separately and turns off timeline snapshots. Check which snapshots exist before you rely on them. Setup doesn't install a service to sync snapshots with Limine, so Snapper may have snapshots even when the boot menu lists none.

### Recover one file

On the running system, list the relevant configuration and compare a chosen snapshot with the current state. Replace `42` with a real root snapshot number. In Snapper comparisons, `0` means the current state.

```sh
sudo snapper -c root list
sudo snapper -c root status 42..0
sudo snapper -c root diff 42..0 /etc/greetd/config.toml
```

To revert `/etc/greetd/config.toml`, save the current file first. Then run `sudo snapper -c root undochange 42..0 /etc/greetd/config.toml` with your snapshot number.

For personal files, run `sudo snapper -c home list`. Find the file under `/home/.snapshots/<number>/snapshot/` and copy it elsewhere for comparison. See the [Snapper manual](https://man.archlinux.org/man/snapper.8.en) for selective restores.

### Restore the root subvolume

The kernel selects `subvol=@` explicitly. Changing the Btrfs default alone will not switch root. A [Btrfs snapshot](https://btrfs.readthedocs.io/en/latest/btrfs-subvolume.html) excludes nested subvolumes and the ESP. Restoring an old root therefore also requires checking home, snapshot storage and the boot images.

Continue only if `@home` sits alongside `@` and `@/.snapshots` is the only nested data subvolume under `@`. If home sits inside `@` or you mount separate subvolumes for package data, logs or snapshots, **stop here**. Switching root may hide those directories. Plan their mounts first with the [Arch Snapper guide](https://wiki.archlinux.org/title/Snapper).

1. From live media, follow [Mount the installed system](#mount-the-installed-system) through the top-level mount only. Check free space, the snapshot list and the selected snapshot's fstab. Confirm the snapshot predates the failure and contains the expected kernel and Limine tools.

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

3. Check that `ro=false` and that the clone's `.snapshots` directory is empty. The commands below keep the previous root and move the snapshot store into the replacement. Run each command separately. Stop if any fails. If the second rename fails, move `@previous` back to `@` before continuing.

   ```sh
   rmdir /mnt/@restored/.snapshots
   mv --no-copy -T /mnt/@ /mnt/@previous
   mv --no-copy -T /mnt/@restored /mnt/@
   mv --no-copy -T /mnt/@previous/.snapshots /mnt/@/.snapshots
   btrfs subvolume list /mnt
   ```

4. Verify `@/.snapshots` contains the original history and `@home` is intact. If the snapshot store move fails, it remains under `@previous`. Resolve that before booting. Resume [mounting the installed root](#mount-the-installed-system) at `umount /mnt`, enter the chroot and [rebuild the kernel images](#repair-the-kernel-and-loader) for the restored packages. The ESP still contains the previous boot files.

Keep `@previous` until boot, user data and both `snapper -c root list` and `snapper -c home list` have been verified. Snapshots on the same disk cannot replace an external backup.

### Undo a root switch

Boot the live USB and mount only the Btrfs top level at `/mnt`. Locate both roots and the snapshot store before you rename anything.

1. If you moved the store, use `mv --no-copy -T` to move it back to `@previous/.snapshots` first.
2. Rename the unsuccessful `@` to an unused name. Rename `@previous` to `@`.
3. Verify the mounts and rebuild the boot images for that root.
