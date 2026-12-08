#!/usr/bin/env bash
# ~/.config/hypr/scripts/display_init.sh
# Display calibration & gammastep autostart for external monitor (HDMI-A-1)

export PATH="$HOME/.local/bin:$HOME/.cargo/bin:/usr/local/bin:/usr/bin:$PATH"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
for sock in "$XDG_RUNTIME_DIR"/wayland-[0-9]; do
    if [ -S "$sock" ] && [ ! -L "$sock" ]; then
        export WAYLAND_DISPLAY=$(basename "$sock")
        break
    fi
done

LOG="/tmp/display_init.log"
exec > "$LOG" 2>&1

echo "[$(date)] Starting display_init.sh..."

# 1. Kill stale instances
killall -q gammastep hyprsunset 2>/dev/null || true
sleep 1

# 2. Wait for Hyprland compositor socket to be fully ready
sleep 1.5

# 3. Start gammastep in background with permanent values
# Applies -O 6700K color temp, -g 0.83:0.88:0.97 gamma curve, -b 1.0 brightness
echo "[$(date)] Launching gammastep with WAYLAND_DISPLAY=$WAYLAND_DISPLAY..."
gammastep -m wayland \
    -O 6700 \
    -g 0.83:0.88:0.97 \
    -b 1 &

echo "[$(date)] gammastep started (PID: $!)."
