#!/usr/bin/env bash
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/../common/bootstrap.sh"
setup_laptop_root

vault=${BACKUP_1PASSWORD_VAULT:-Backups}

# Each secret is "<1Password item>/<field>|<file under $HOME>".
# Each job is "<LaunchAgent label>|<hour>|<script in ~/.local/bin> [args]".
# Each check is a command that must succeed once the backups can run.
case "${1:-}" in
brighid)
  secrets=(
    "Brighid T5 restic repository/password|.config/brighid-backup/repository-password"
    "Brighid B2 restic repository/password|.config/brighid-backup/b2/repository-password"
    "Backblaze B2 App Key/Key ID|.config/brighid-backup/b2/key-id"
    "Backblaze B2 App Key/Application key|.config/brighid-backup/b2/application-key"
    "Backup health checks/Brighid T5|.config/brighid-backup/healthchecks-url"
    "Backup health checks/Brighid B2|.config/brighid-backup/b2/healthchecks-url"
    "Pi T5 restic repository/password|.config/rpi-backup/repository-password"
    "Pi B2 restic repository/password|.config/rpi-backup/b2/repository-password"
    "Backup health checks/Pi|.config/rpi-backup/healthchecks-url"
  )
  jobs=(
    "local.brighid-backup-b2|2|brighid-backup --b2"
    "local.brighid-backup|3|brighid-backup"
    "local.rpi-backup|6|rpi-backup"
  )
  checks=(
    "brighid-backup-b2 cat config"
    "brighid-backup cat config"
    "rpi-backup-b2 cat config"
    "rpi-backup cat config"
    "ssh -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=yes pi@rpi.local true"
  )
  ;;
pyra)
  secrets=(
    "Pyra B2 restic repository/password|.config/pyra-backup/repository-password"
    "Backblaze B2 App Key/Key ID|.config/pyra-backup/key-id"
    "Backblaze B2 App Key/Application key|.config/pyra-backup/application-key"
    "Pyra T5 restic repository/password|.config/pyra-backup/t5/repository-password"
  )
  jobs=(
    "local.pyra-backup|18|pyra-backup"
    "local.pyra-backup-t5|19|pyra-backup --t5"
  )
  checks=(
    "pyra-backup cat config"
    "pyra-backup --t5 cat config"
  )
  ;;
*)
  die "Usage: $0 pyra|brighid"
  ;;
esac

install_secrets() {
  local entry reference file missing=()

  for entry in "${secrets[@]}"; do
    file="$HOME/${entry#*|}"
    [[ -s "$file" ]] || missing+=("$entry")
  done

  if [[ "${#missing[@]}" -eq 0 ]]; then
    log "Backup credentials are already in place"
    return
  fi

  # The 1Password app integration needs no session; sign in only without it.
  if ! op vault get "$vault" >/dev/null 2>&1; then
    signin_1password
  fi
  for entry in "${missing[@]}"; do
    reference="op://${vault}/${entry%|*}"
    file="$HOME/${entry#*|}"
    log "Writing ~/${entry#*|} from 1Password"
    (
      umask 077
      mkdir -p "$(dirname -- "$file")"
      value=$(op read --no-newline "$reference") || exit
      [[ -n "$value" ]] || die "$reference is empty"
      printf '%s\n' "$value" >"$file.tmp"
      mv "$file.tmp" "$file"
    )
  done
}

install_job() {
  local label=$1 hour=$2 command=$3
  local name=${label#local.}
  local plist="$HOME/Library/LaunchAgents/$label.plist"
  local domain="gui/$(id -u)"
  local arguments="" argument staged
  local -a words

  read -r -a words <<<"$command"
  [[ -x "$HOME/.local/bin/${words[0]}" ]] ||
    die "~/.local/bin/${words[0]} is missing; run ./setup macos ${host} first"

  words[0]="$HOME/.local/bin/${words[0]}"
  for argument in "${words[@]}"; do
    arguments+="    <string>${argument}</string>"$'\n'
  done

  mkdir -p "$HOME/Library/LaunchAgents" "$HOME/Library/Logs/$name"
  staged=$(mktemp "$plist.XXXXXX")
  cat >"$staged" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>${label}</string>
  <key>ProgramArguments</key>
  <array>
${arguments}  </array>
  <key>StartCalendarInterval</key>
  <dict>
    <key>Hour</key>
    <integer>${hour}</integer>
    <key>Minute</key>
    <integer>0</integer>
  </dict>
  <key>StandardOutPath</key>
  <string>${HOME}/Library/Logs/${name}/stdout.log</string>
  <key>StandardErrorPath</key>
  <string>${HOME}/Library/Logs/${name}/stderr.log</string>
</dict>
</plist>
EOF
  chmod 644 "$staged"
  plutil -lint -s "$staged" >/dev/null

  if cmp -s "$staged" "$plist" && launchctl print "$domain/$label" >/dev/null 2>&1; then
    rm "$staged"
    log "$label is up to date"
    return
  fi

  log "Loading $label (daily at ${hour}:00)"
  mv "$staged" "$plist"
  launchctl bootout "$domain/$label" 2>/dev/null || true
  launchctl bootstrap "$domain" "$plist"
}

run_checks() {
  local check failures=0

  for check in "${checks[@]}"; do
    if (cd "$HOME" && PATH="$HOME/.local/bin:$PATH" && eval "$check") >/dev/null 2>&1; then
      log "OK: $check"
    else
      printf 'Warning: %s failed\n' "$check" >&2
      failures=$((failures + 1))
    fi
  done

  if [[ "$failures" -gt 0 ]]; then
    cat >&2 <<'EOF'
Some checks failed. The T5 must be mounted and unlocked on Brighid, Pyra
needs SSH access to brighid.local, and Brighid needs SSH access to
pi@rpi.local. Rerun ./setup backups after fixing them.
EOF
    return 1
  fi
}

host=$1
require_command restic "run backups"

log "Setting up backups on ${host}"
install_secrets
for job in "${jobs[@]}"; do
  IFS='|' read -r label hour command <<<"$job"
  install_job "$label" "$hour" "$command"
done
run_checks
log "Backup setup complete"
