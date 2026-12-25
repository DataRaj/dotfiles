#!/bin/bash
# Searchable enabled keybinds from hyprland.lua using rofi

pkill yad 2>/dev/null || true
if pidof rofi >/dev/null; then
  pkill rofi
fi

KEYBINDS=$(grep -E '^[[:space:]]*hl\.bind\(' "$HOME/.config/hypr/hyprland.lua")

if [[ -z "$KEYBINDS" ]]; then
    echo "No keybinds found."
    exit 1
fi

echo "$KEYBINDS" | rofi -dmenu -i -p "Keybinds" -config ~/.config/rofi/config-keybinds.rasi
