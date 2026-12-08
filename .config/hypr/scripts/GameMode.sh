#!/bin/bash
# /* ---- 💫 https://github.com/JaKooLit 💫 ---- */  ##
# Game Mode. Turning off all animations

notif="$HOME/.config/swaync/images/bell.png"
SCRIPTSDIR="$HOME/.config/hypr/scripts"

HYPRGAMEMODE=$(hyprctl getoption animations:enabled 2>/dev/null | awk 'NR==1{print $2}')
if [ "$HYPRGAMEMODE" = "true" ] || [ "$HYPRGAMEMODE" = "1" ]; then
    hyprctl eval "hl.config({ animations = { enabled = false }, decoration = { shadow = { enabled = false }, blur = { passes = 0 }, rounding = 0 }, general = { gaps_in = 0, gaps_out = 0, border_size = 1 } })"
    notify-send -e -u low -i "$notif" " Gamemode:" " enabled"
    exit
else
	swww-daemon --format xrgb 2>/dev/null && swww img "$HOME/.config/rofi/.current_wallpaper" 2>/dev/null &
	sleep 0.5
	${SCRIPTSDIR}/Refresh.sh
    notify-send -e -u normal -i "$notif" " Gamemode:" " disabled"
    exit
fi
