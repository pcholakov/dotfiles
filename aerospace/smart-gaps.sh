#!/bin/bash
# Centres a lone tiled window on the Dell monitor: while its visible workspace
# shows one window at a time (exactly one tiled window, or a root accordion
# stack), the outer gap per side is CENTRED_GAP; anything else gets 0.
#
# AeroSpace has no window-count-dependent gaps, so this rewrites the Dell's gap
# value in the config and reloads it. It runs from AeroSpace callbacks
# (focus change, workspace change, new window) and exits early when the gap
# already matches, so frequent invocation is cheap and reloads cannot loop.
set -euo pipefail

AEROSPACE=/opt/homebrew/bin/aerospace
CONFIG="$HOME/.aerospace.toml"
MONITOR_NAME_PATTERN='DELL'

# The Dell is 3008pt wide: 600 per side leaves ~60% (1808pt).
# Mod+F (fullscreen --no-outer-gaps) widens one window past it on demand.
CENTRED_GAP=600

monitor_id=$("$AEROSPACE" list-monitors --format '%{monitor-id}|%{monitor-name}' \
  | awk -F'|' -v pattern="$MONITOR_NAME_PATTERN" 'index($2, pattern) { gsub(/ /, "", $1); print $1; exit }')
[ -n "$monitor_id" ] || exit 0

tiled_count=$("$AEROSPACE" list-windows --monitor "$monitor_id" --workspace visible \
  --format '%{window-layout}' | grep -cE 'tiles|accordion' || true)

root_layout=$("$AEROSPACE" list-workspaces --monitor "$monitor_id" --visible \
  --format '%{workspace-root-container-layout}')

if [ "$tiled_count" -eq 1 ] || [[ "$root_layout" == *accordion ]]; then
  desired_gap=$CENTRED_GAP
else
  desired_gap=0
fi

current_gap=$(grep -oE "monitor\.\"$MONITOR_NAME_PATTERN\" = [0-9]+" "$CONFIG" | head -1 | grep -oE '[0-9]+$')
[ "$current_gap" = "$desired_gap" ] && exit 0

sed -i '' -E "s/(monitor\.\"$MONITOR_NAME_PATTERN\" = )[0-9]+/\1$desired_gap/g" "$CONFIG"
"$AEROSPACE" reload-config
