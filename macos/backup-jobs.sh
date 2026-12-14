#!/usr/bin/env bash
# Shared profile data is read by setup and doctor.
# shellcheck disable=SC2034
set -euo pipefail

case "$1" in
brighid)
  jobs=(
    "local.brighid-backup-b2|2|brighid-backup --b2"
    "local.brighid-backup|3|brighid-backup"
    "local.rpi-backup|6|rpi-backup"
  )
  ;;
pyra)
  jobs=(
    "local.pyra-backup|18|pyra-backup --b2"
    "local.pyra-backup-t5|19|pyra-backup"
  )
  ;;
esac
