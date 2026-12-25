#!/usr/bin/env bash
# Refresh.sh — Refresh Waybar, SwayNC, Rofi, and Multi-Monitor Eww Desktop Widgets
export PATH="/home/dataraj/.local/bin:/home/dataraj/.cargo/bin:/usr/local/bin:/usr/bin:$PATH"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
for sock in "$XDG_RUNTIME_DIR"/wayland-[0-9]; do
    if [ -S "$sock" ] && [ ! -L "$sock" ]; then
        export WAYLAND_DISPLAY=$(basename "$sock")
        break
    fi
done

_ps=(waybar rofi swaync)
for _prs in "${_ps[@]}"; do
    if pidof "${_prs}" >/dev/null; then
        pkill "${_prs}"
    fi
done

sleep 0.3
swaync >/dev/null 2>&1 &
waybar >/dev/null 2>&1 &

# Reload & sync Eww across ALL currently connected monitors (including hotplugged HDMI-A-1)
if pidof eww >/dev/null; then
    /home/dataraj/.local/bin/eww reload >/dev/null 2>&1 || true
    /home/dataraj/.config/hypr/scripts/launch-eww.sh --sync >/dev/null 2>&1 &
else
    /home/dataraj/.config/hypr/scripts/launch-eww.sh --sync >/dev/null 2>&1 &
fi

exit 0
