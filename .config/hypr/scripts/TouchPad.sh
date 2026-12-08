#!/bin/bash
# /* ---- 💫 https://github.com/JaKooLit 💫 ---- */  ##
# For disabling touchpad.

notif="$HOME/.config/swaync/images/bell.png"
export STATUS_FILE="$XDG_RUNTIME_DIR/touchpad.status"
TOUCHPAD_NAME="dell0a77:00-06cb:ce26-touchpad"

enable_touchpad() {
    printf "true" >"$STATUS_FILE"
    notify-send -u low -i "$notif" " Enabling" " touchpad"
    hyprctl eval "hl.device({ name = '$TOUCHPAD_NAME', enabled = true })"
}

disable_touchpad() {
    printf "false" >"$STATUS_FILE"
    notify-send -u low -i "$notif" " Disabling" " touchpad"
    hyprctl eval "hl.device({ name = '$TOUCHPAD_NAME', enabled = false })"
}

if ! [ -f "$STATUS_FILE" ]; then
  enable_touchpad
else
  if [ "$(cat "$STATUS_FILE")" = "true" ]; then
    disable_touchpad
  else
    enable_touchpad
  fi
fi
