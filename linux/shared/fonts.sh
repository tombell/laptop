#!/usr/bin/env bash
set -euo pipefail

FONT_VERSION=34.3.0

fonts_dir="$HOME/.local/share/fonts"
font_path="$fonts_dir/IosevkaCustom.ttc"
font_stamp="$fonts_dir/.IosevkaCustom.version"

download_custom_iosevka() {
  local temp_dir=$1
  local font_url="https://tombell-homebrew-assets.s3.us-east-1.amazonaws.com/IosevkaCustom-$FONT_VERSION.zip"

  curl -fL "$font_url" -o "$temp_dir/IosevkaCustom.zip"
  unzip -q "$temp_dir/IosevkaCustom.zip" -d "$temp_dir"
  mkdir -p "$fonts_dir"
  mv "$temp_dir/IosevkaCustom.ttc" "$font_path"
  printf '%s\n' "$FONT_VERSION" >"$font_stamp"
}

if [[ -e "$font_path" && "$(cat "$font_stamp" 2>/dev/null || true)" == "$FONT_VERSION" ]]; then
  log "Custom Iosevka $FONT_VERSION is already installed"
else
  require_command curl "download custom Iosevka"
  require_command unzip "extract custom Iosevka"
  log "Installing custom Iosevka $FONT_VERSION"
  with_temp_dir download_custom_iosevka

  if command -v fc-cache &>/dev/null; then
    fc-cache -f "$fonts_dir"
  fi
fi
