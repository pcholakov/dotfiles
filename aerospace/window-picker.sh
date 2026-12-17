#!/bin/bash
# Fuzzy-picks a window on the focused workspace (choose-gui) and either
#   focus (default): focuses it, or
#   pair:            moves the focused window and the picked one to the
#                    pair workspace (5), side by side. Run pair again from the
#                    pair workspace to send its windows back where they came
#                    from.
# Windows of apps hidden with Cmd+H are listed too, marked "(hidden)": they
# still belong to this workspace as far as AeroSpace is concerned. Absolute
# paths because AeroSpace runs this without the login shell's PATH.

aerospace=/opt/homebrew/bin/aerospace
choose=/opt/homebrew/bin/choose
mode=${1:-focus}
pair_workspace=5
origin_file="/tmp/aerospace-pair-origin-$USER"

current_workspace=$("$aerospace" list-workspaces --focused)

if [ "$mode" = pair ] && [ "$current_workspace" = "$pair_workspace" ]; then
  origin=$(cat "$origin_file" 2>/dev/null || echo 1)
  for id in $("$aerospace" list-windows --workspace "$pair_workspace" --format '%{window-id}'); do
    "$aerospace" move-node-to-workspace --window-id "$id" "$origin"
  done
  "$aerospace" workspace "$origin"
  exit 0
fi

focused_id=$("$aerospace" list-windows --focused --format '%{window-id}' 2>/dev/null)
windows=$("$aerospace" list-windows --workspace focused \
  --format '%{window-id}|%{window-layout}|%{app-name}|%{window-title}')

ids=()
labels=()
while IFS='|' read -r id layout app title; do
  [ -z "$id" ] && continue
  [ "$mode" = pair ] && [ "$id" = "$focused_id" ] && continue
  ids+=("$id")
  case "$layout" in
    floating) app="$app (floating)" ;;
    macos_native_window_of_hidden_app) app="$app (hidden)" ;;
  esac
  labels+=("$app: $title")
done <<< "$windows"
[ "${#ids[@]}" -eq 0 ] && exit 0

if [ "$mode" = pair ]; then prompt='Show side by side with'; else prompt='Window on this workspace'; fi
index=$(printf '%s\n' "${labels[@]}" | "$choose" -i -z -a -n 15 -w 40 -p "$prompt")
[ -z "$index" ] || [ "$index" -lt 0 ] && exit 0
picked_id=${ids[$index]}

if [ "$mode" = focus ]; then
  "$aerospace" focus --window-id "$picked_id"
  exit 0
fi

[ -n "$focused_id" ] || exit 0
echo "$current_workspace" > "$origin_file"
"$aerospace" move-node-to-workspace --window-id "$focused_id" "$pair_workspace"
"$aerospace" move-node-to-workspace --window-id "$picked_id" "$pair_workspace"
# summon, not workspace: an unseen workspace reappears on whichever monitor
# it was last on, which may not be the one the two windows came from.
"$aerospace" summon-workspace "$pair_workspace"
"$aerospace" layout --workspace "$pair_workspace" --root h_tiles
