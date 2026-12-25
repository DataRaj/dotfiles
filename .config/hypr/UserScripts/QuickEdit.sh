#!/bin/bash
# Rofi menu for Quick Edit/View of active configs (SUPER + J)

edit=${EDITOR:-nvim}
tty=foot

menu() {
    cat <<EOF
1. Edit Hyprland Config (hyprland.lua)
2. Edit Hyprlock Config (hyprlock.conf)
3. Edit Hypridle Config (hypridle.conf)
4. Edit Pyprland Config (pyprland.toml)
5. Edit Eww Widgets (eww.yuck)
6. Edit Eww Styles (eww.scss)
7. Edit Waybar Config
8. Edit Rofi Wallpaper Strip
EOF
}

if pidof rofi >/dev/null; then
  pkill rofi
fi

choice=$(menu | rofi -i -dmenu -config ~/.config/rofi/config-compact.rasi | cut -d. -f1)
case $choice in
    1) file="$HOME/.config/hypr/hyprland.lua" ;;
    2) file="$HOME/.config/hypr/hyprlock.conf" ;;
    3) file="$HOME/.config/hypr/hypridle.conf" ;;
    4) file="$HOME/.config/hypr/pyprland.toml" ;;
    5) file="$HOME/.config/eww/eww.yuck" ;;
    6) file="$HOME/.config/eww/eww.scss" ;;
    7) file="$HOME/.config/waybar/config" ;;
    8) file="$HOME/.config/rofi/config-wallpaper.rasi" ;;
    *) exit 0 ;;
esac

"$tty" -e "$edit" "$file"
