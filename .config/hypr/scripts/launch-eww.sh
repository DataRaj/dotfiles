#!/usr/bin/env bash
# launch-eww.sh — multi-monitor autostart for eww daemon, depth clock, and interactive desktop widgets
LOG="/tmp/eww-launch.log"
exec > "$LOG" 2>&1

echo "[$(date)] Starting eww multi-monitor launcher..."

export PATH="/home/dataraj/.local/bin:/home/dataraj/.cargo/bin:/usr/local/bin:/usr/bin:$PATH"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

# Always select the real Wayland socket (not a symlink)
for sock in "$XDG_RUNTIME_DIR"/wayland-[0-9]; do
    if [ -S "$sock" ] && [ ! -L "$sock" ]; then
        export WAYLAND_DISPLAY=$(basename "$sock")
        break
    fi
done
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-1}"
echo "[$(date)] Using WAYLAND_DISPLAY=$WAYLAND_DISPLAY"

EWW="/home/dataraj/.local/bin/eww"

# Clean stale eww instances
pkill -9 -x eww 2>/dev/null || true
rm -f "$XDG_RUNTIME_DIR"/eww-server_* 2>/dev/null || true
sleep 0.3

# Start daemon
"$EWW" daemon &

ready=false
for i in {1..50}; do
    if "$EWW" ping 2>/dev/null; then
        echo "[$(date)] eww daemon ready (attempt $i)."
        ready=true
        break
    fi
    sleep 0.2
done

if [ "$ready" = false ]; then
    echo "[$(date)] ERROR: eww daemon failed to start."
    exit 1
fi

sleep 0.3

# Detect active monitors via hyprctl and open widgets on ALL connected displays
MONITORS=$(hyprctl monitors -j 2>/dev/null | jq -r '.[].name' || echo "eDP-1 HDMI-A-1")
echo "[$(date)] Detected monitors: $MONITORS"

WINS=()
for mon in $MONITORS; do
    if [ "$mon" = "eDP-1" ]; then
        WINS+=("depth_clock_edp" "desktop_widgets_edp")
    elif [ "$mon" = "HDMI-A-1" ]; then
        WINS+=("depth_clock_hdmi" "desktop_widgets_hdmi")
    fi
done

if [ ${#WINS[@]} -gt 0 ]; then
    "$EWW" open-many "${WINS[@]}" 2>/dev/null || true
fi

echo "[$(date)] Active windows:"
"$EWW" active-windows 2>/dev/null || true
echo "[$(date)] Multi-monitor eww launch complete."
