#!/bin/bash
# Lists the focused workspace's windows in a fuzzy picker (choose-gui) and
# focuses the one picked. Windows of apps hidden with Cmd+H are listed too,
# marked "(hidden)": they still belong to this workspace as far as AeroSpace
# is concerned. Absolute paths because AeroSpace runs this without the login
# shell's PATH.

aerospace=/opt/homebrew/bin/aerospace
choose=/opt/homebrew/bin/choose

windows=$("$aerospace" list-windows --workspace focused \
  --format '%{window-id}|%{window-layout}|%{app-name}|%{window-title}')
[ -z "$windows" ] && exit 0

ids=()
labels=()
while IFS='|' read -r id layout app title; do
  ids+=("$id")
  case "$layout" in
    floating) app="$app (floating)" ;;
    macos_native_window_of_hidden_app) app="$app (hidden)" ;;
  esac
  labels+=("$app: $title")
done <<< "$windows"

index=$(printf '%s\n' "${labels[@]}" | "$choose" -i -z -a -n 15 -w 40 -p 'Window on this workspace')
[ -z "$index" ] || [ "$index" -lt 0 ] && exit 0

"$aerospace" focus --window-id "${ids[$index]}"
