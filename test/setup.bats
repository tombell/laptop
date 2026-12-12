#!/usr/bin/env bats

load test_helper

@test "prints usage with no arguments" {
  run "$ROOT_DIR/setup"
  [ "$status" -eq 0 ]
  [[ "$output" == Usage:* ]]
}

@test "prints usage for --help and -h" {
  run "$ROOT_DIR/setup" --help
  [ "$status" -eq 0 ]
  run "$ROOT_DIR/setup" -h
  [ "$status" -eq 0 ]
}

@test "rejects unknown profiles with status 2" {
  run "$ROOT_DIR/setup" windows
  [ "$status" -eq 2 ]
  [[ "$output" == Usage:* ]]
}

@test "profiles reject unknown machines with status 2" {
  local command
  for command in "macos unknown" "macos" "backups mythra" "arch os unknown" "arch os"; do
    # shellcheck disable=SC2086
    run "$ROOT_DIR/setup" $command
    [ "$status" -eq 2 ]
    [[ "$output" == "Usage: ./setup ${command%% *}"* ]]
  done
}

@test "profiles reject extra arguments" {
  local command
  for command in "arch user extra" "debian rpi extra" "macos pyra extra" "arch os thinkpad extra"; do
    # shellcheck disable=SC2086
    run "$ROOT_DIR/setup" $command
    [ "$status" -eq 2 ]
  done
}
