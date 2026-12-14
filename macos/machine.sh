#!/usr/bin/env bash
# Shared profile data is read by setup and doctor.
# shellcheck disable=SC2034
set -euo pipefail

case "${1:-}" in
pyra)
  computer_name=Pyra
  role=personal
  ;;
mythra)
  computer_name=Mythra
  role=personal
  ;;
brighid)
  computer_name=Brighid
  role=mini
  ;;
*)
  usage_error "./setup macos pyra|mythra|brighid"
  ;;
esac
