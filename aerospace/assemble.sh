#!/usr/bin/env bash
set -euo pipefail

# AeroSpace shortcuts don't search /usr/local/bin, where Homebrew is on Intel Macs.
export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"

# Move open windows to their usual workspaces. Run it any time:
#   ~/.config/aerospace/assemble.sh
#
# To find an app's bundle ID: aerospace list-windows --all --format '%{app-bundle-id}'

# Map bundle IDs -> target workspace
move_app_windows() {
    local bundle_id="$1"
    local workspace="$2"

    while IFS='|' read -r win_id app_id; do
        if [[ "$app_id" == "$bundle_id" ]]; then
            # Keep going if a window was closed in the meantime.
            aerospace move-node-to-workspace --window-id "$win_id" "$workspace" </dev/null ||
                echo "Could not move window $win_id ($bundle_id)" >&2
        fi
    done < <(aerospace list-windows --all --format '%{window-id}|%{app-bundle-id}')
}

move_app_windows "com.google.Chrome" "1"
move_app_windows "com.microsoft.VSCode" "2"
move_app_windows "com.mitchellh.ghostty" "3"
move_app_windows "us.zoom.xos" "8"
move_app_windows "com.tinyspeck.slackmacgap" "9"
move_app_windows "md.obsidian" "9"
