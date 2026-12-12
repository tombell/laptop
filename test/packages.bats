#!/usr/bin/env bats

load test_helper

setup() {
  load_bootstrap
}

@test "package lists drop comments and blank lines, trim, and dedupe" {
  printf '%s\n' 'git  # version control' '' '   # only a comment' '  curl  ' 'git' >"$BATS_TEST_TMPDIR/one.txt"
  printf '%s\n' 'bat' >"$BATS_TEST_TMPDIR/two.txt"
  run read_package_list "$BATS_TEST_TMPDIR/one.txt" "$BATS_TEST_TMPDIR/two.txt"
  [ "$status" -eq 0 ]
  [ "$output" = $'bat\ncurl\ngit' ]
}

@test "every package manifest parses to at least one package" {
  local manifest
  for manifest in "$ROOT_DIR"/linux/debian/packages/*.txt "$ROOT_DIR"/linux/arch/packages/*/pacman.txt; do
    [ -n "$(read_package_list "$manifest")" ]
  done
}
