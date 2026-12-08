#!/bin/bash
# /* ---- 💫 https://github.com/JaKooLit 💫 ---- */  ##
# for changing Hyprland Layouts (Master or Dwindle) on the fly

notif="$HOME/.config/swaync/images/bell.png"

LAYOUT=$(hyprctl -j getoption general:layout 2>/dev/null | jq -r '.str' 2>/dev/null)

case "$LAYOUT" in
"master")
	hyprctl eval "hl.config({ general = { layout = 'dwindle' } })"
	notify-send -e -u low -i "$notif" " Dwindle Layout"
	;;
"dwindle")
	hyprctl eval "hl.config({ general = { layout = 'master' } })"
	notify-send -e -u low -i "$notif" " Master Layout"
	;;
*)
	hyprctl eval "hl.config({ general = { layout = 'dwindle' } })"
	notify-send -e -u low -i "$notif" " Dwindle Layout"
	;;
esac
