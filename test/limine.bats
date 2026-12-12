#!/usr/bin/env bats

load test_helper

setup() {
  load_bootstrap
  # shellcheck source=linux/arch/bootloader.sh
  source "$ROOT_DIR/linux/arch/bootloader.sh"
  uuid=01234567-89ab-cdef-0123-456789abcdef
}

stub_cmdline() {
  limine-entry-tool() {
    printf '%s\n' "$STUB_CMDLINE"
  }
}

@test "kernel command line includes the LUKS mapping and extra parameters" {
  run write_limine_kernel_cmdline "$uuid" "foo=bar"
  [ "$status" -eq 0 ]
  [[ "$output" == 'KERNEL_CMDLINE[default]="rd.luks.name='"$uuid"'=root root=/dev/mapper/root '* ]]
  [[ "$output" == *' foo=bar"' ]]
}

@test "limine defaults follow the kernel command line" {
  run write_limine_defaults <<<"first"
  [ "${lines[0]}" = first ]
  [ "${lines[1]}" = ESP_PATH=/boot ]
}

@test "accepts a matching command line" {
  stub_cmdline
  STUB_CMDLINE="quiet rd.luks.name=$uuid=root root=/dev/mapper/root rw"
  run validate_limine_kernel_cmdlines "$uuid" root linux
  [ "$status" -eq 0 ]
}

@test "rejects a missing LUKS mapping" {
  stub_cmdline
  STUB_CMDLINE="quiet root=/dev/mapper/root"
  run validate_limine_kernel_cmdlines "$uuid" root linux
  [ "$status" -eq 1 ]
  [[ "$output" == *"Missing root encryption parameters for linux"* ]]
}

@test "rejects legacy encryption parameters" {
  stub_cmdline
  STUB_CMDLINE="rd.luks.name=$uuid=root root=/dev/mapper/root cryptdevice=UUID=x:root"
  run validate_limine_kernel_cmdlines "$uuid" root linux
  [ "$status" -eq 1 ]
  [[ "$output" == *"Legacy encryption parameter"* ]]
}

@test "rejects a conflicting root device" {
  stub_cmdline
  STUB_CMDLINE="rd.luks.name=$uuid=root root=/dev/mapper/root root=/dev/sda2"
  run validate_limine_kernel_cmdlines "$uuid" root linux
  [ "$status" -eq 1 ]
  [[ "$output" == *"Conflicting root device"* ]]
}

stub_boot() {
  STUB_BOOT="$BATS_TEST_TMPDIR/boot"
  mkdir -p "$STUB_BOOT"
  export STUB_BOOT
  sudo() {
    case "$1" in
    sh) (cd "$STUB_BOOT" && sh -c "${3/cd \/boot || exit 1/:}") ;;
    install) cp "${@: -2:1}" "$STUB_BOOT/limine.conf" ;;
    *) "$@" ;;
    esac
  }
}

@test "menu config replaces managed options and keeps boot entries" {
  stub_boot
  cat >"$STUB_BOOT/limine.conf" <<'CONF'
timeout: 10
default_entry: 1
custom_option: keep
# Terminal colors (Tokyo Night palette)

/Arch Linux
    protocol: efi
    comment: linux
CONF
  run configure_limine_menu
  [ "$status" -eq 0 ]

  result=$(cat "$STUB_BOOT/limine.conf")
  [[ "$result" == *"default_entry: 2"* ]]
  [[ "$result" != *"default_entry: 1"* ]]
  [[ "$result" == *"timeout: 10"* ]]
  [[ "$result" == *"custom_option: keep"* ]]
  [ "$(grep -c 'Terminal colors' <<<"$result")" -eq 1 ]
  [[ "$result" == *$'/Arch Linux\n    protocol: efi\n    comment: linux'* ]]
}

@test "menu config is created when none exists" {
  stub_boot
  run configure_limine_menu
  [ "$status" -eq 0 ]
  cmp -s "$STUB_BOOT/limine.conf" "$ROOT_DIR/linux/arch/limine.conf"
}
