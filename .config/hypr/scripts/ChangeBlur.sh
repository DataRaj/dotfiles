#!/bin/bash
# /* ---- 💫 https://github.com/JaKooLit 💫 ---- */  ##
# Script for changing blurs on the fly

notif="$HOME/.config/swaync/images/bell.png"

STATE=$(hyprctl -j getoption decoration:blur:passes 2>/dev/null | jq ".int" 2>/dev/null || echo 0)

if [ "${STATE}" == "2" ]; then
	hyprctl eval "hl.config({ decoration = { blur = { size = 2, passes = 1 } } })"
 	notify-send -e -u low -i "$notif" " Less Blur"
else
	hyprctl eval "hl.config({ decoration = { blur = { size = 5, passes = 2 } } })"
  	notify-send -e -u low -i "$notif" " Normal Blur"
fi
