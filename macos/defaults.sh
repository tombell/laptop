#!/usr/bin/env bash
set -euo pipefail

log "Configuring macOS defaults"

snapshot_defaults() {
  defaults export com.apple.dock - 2>/dev/null || true
  defaults export com.apple.finder - 2>/dev/null || true
}

defaults_before=$(snapshot_defaults)

# Appearance
# Small sidebar icons
defaults write NSGlobalDomain NSTableViewDefaultSizeMode -int 1
defaults write NSGlobalDomain AppleShowScrollBars -string "WhenScrolling"

# Desktop and Dock
defaults write com.apple.dock autohide -int 1
defaults write com.apple.dock show-recents -int 0
defaults write com.apple.dock tilesize -int 33
defaults write com.apple.dock size-immutable -int 1
defaults write com.apple.WindowManager EnableStandardClickToShowDesktop -int 0
defaults write com.apple.WindowManager StandardHideWidgets -int 1
defaults write com.apple.WindowManager StageManagerHideWidgets -int 1
defaults write com.apple.dock mru-spaces -int 0
# Disable the bottom-right hot corner
defaults write com.apple.dock wvous-br-corner -int 1
defaults write com.apple.dock wvous-br-modifier -int 0

# Menu bar
defaults write com.apple.menuextra.clock ShowDate -int 2
defaults write com.apple.menuextra.clock ShowDayOfWeek -int 0

# Sound
defaults write NSGlobalDomain com.apple.sound.beep.feedback -int 1

# Lock screen
defaults -currentHost write com.apple.screensaver idleTime -int 0

# Keyboard
defaults write NSGlobalDomain ApplePressAndHoldEnabled -int 0
# Enable full keyboard navigation
defaults write NSGlobalDomain AppleKeyboardUIMode -int 3
defaults write NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -int 0
defaults write NSGlobalDomain NSAutomaticCapitalizationEnabled -int 0
defaults write NSGlobalDomain NSAutomaticInlinePredictionEnabled -int 0
defaults write NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled -int 0
defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -int 0
defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -int 0

# TODO: Verify tap-to-click and natural scrolling settings on macOS Tahoe.

# Finder
defaults write com.apple.finder ShowHardDrivesOnDesktop -int 0
defaults write com.apple.finder ShowExternalHardDrivesOnDesktop -int 0
defaults write com.apple.finder ShowRemovableMediaOnDesktop -int 0
defaults write com.apple.finder ShowMountedServersOnDesktop -int 0
# Open new Finder windows in the home folder
defaults write com.apple.finder NewWindowTarget -string "PfHm"
defaults write NSGlobalDomain AppleShowAllExtensions -int 1
defaults write com.apple.finder FXEnableExtensionChangeWarning -int 0
chflags nohidden ~/Library
# Prefer list view
defaults write com.apple.finder FXPreferredViewStyle -string "Nlsv"

# Restart apps
if [[ "$(snapshot_defaults)" != "$defaults_before" ]]; then
  log "Restarting Dock and Finder"
  killall Dock 2>/dev/null || true
  killall Finder 2>/dev/null || true
fi
