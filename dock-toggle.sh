#!/usr/bin/env bash
#
# dock-toggle.sh — make the macOS Dock behave more like the Windows taskbar.
#
# Usage:
#   ./dock-toggle.sh enable    # apply Windows-like behavior
#   ./dock-toggle.sh disable   # restore macOS defaults
#   ./dock-toggle.sh status    # show current settings
#
# Note: macOS does not natively support true click-to-toggle (focus -> hide,
# unfocused -> show). This script enables the closest native approximation:
#   - single-app mode: clicking a Dock icon hides all OTHER apps
#   - minimize-to-application: minimized windows collapse into the app icon
# For true toggle behavior, install Hammerspoon (see README at end).

set -euo pipefail

cmd="${1:-status}"

apply() {
    local value="$1"
    defaults write com.apple.dock single-app -bool "$value"
    defaults write com.apple.dock minimize-to-application -bool "$value"
    killall Dock
}

case "$cmd" in
    enable)
        echo "Enabling Windows-like Dock behavior..."
        apply true
        echo "Done. Click a Dock icon to focus an app and hide the others."
        ;;
    disable)
        echo "Restoring macOS default Dock behavior..."
        apply false
        echo "Done."
        ;;
    status)
        echo "single-app             = $(defaults read com.apple.dock single-app 2>/dev/null || echo '(default: false)')"
        echo "minimize-to-application = $(defaults read com.apple.dock minimize-to-application 2>/dev/null || echo '(default: false)')"
        ;;
    *)
        echo "Usage: $0 {enable|disable|status}" >&2
        exit 1
        ;;
esac

# --- For TRUE Windows-style toggle (click focused app -> hide it) ---
#
# Install Hammerspoon (https://www.hammerspoon.org/) and add to ~/.hammerspoon/init.lua:
#
#   -- Bind a hotkey (or use a Dock-click watcher) to toggle the frontmost app
#   hs.hotkey.bind({"cmd", "alt"}, "H", function()
#     local app = hs.application.frontmostApplication()
#     if app then app:hide() end
#   end)
#
# Hammerspoon cannot directly intercept Dock clicks, but you can bind a hotkey
# or use `hs.application.watcher` for similar workflows.
