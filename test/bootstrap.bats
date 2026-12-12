#!/usr/bin/env bats

load test_helper

setup() {
  load_bootstrap
}

@test "with_temp_dir removes the directory after success" {
  record() { printf '%s\n' "$1" >"$BATS_TEST_TMPDIR/dir"; }
  run with_temp_dir record
  [ "$status" -eq 0 ]
  [ ! -e "$(cat "$BATS_TEST_TMPDIR/dir")" ]
}

@test "with_temp_dir stops at the first failure and still cleans up" {
  fail_early() {
    set -e
    printf '%s\n' "$1" >"$BATS_TEST_TMPDIR/dir"
    false
    touch "$BATS_TEST_TMPDIR/continued"
  }
  run with_temp_dir fail_early
  [ "$status" -ne 0 ]
  [ ! -e "$BATS_TEST_TMPDIR/continued" ]
  [ ! -e "$(cat "$BATS_TEST_TMPDIR/dir")" ]
}
