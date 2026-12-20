#!/usr/bin/env bash
# Super+Space: hop between tiled and floating windows (sway's focus mode_toggle)

if [ "$(hyprctl activewindow -j | jq -r '.floating')" = "true" ]; then
  hyprctl dispatch cyclenext tiled
else
  hyprctl dispatch cyclenext floating
fi
