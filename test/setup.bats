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

@test "rejects unknown commands with status 2" {
  run "$ROOT_DIR/setup" macos unknown
  [ "$status" -eq 2 ]
  [[ "$output" == Usage:* ]]
}

@test "rejects extra arguments" {
  run "$ROOT_DIR/setup" arch user extra
  [ "$status" -eq 2 ]
}
