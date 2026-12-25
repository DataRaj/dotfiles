#!/usr/bin/env bash
# launch-eww.sh — singleton multi-monitor launcher & hotplug sync for Eww widgets
export PATH="/home/dataraj/.local/bin:/home/dataraj/.cargo/bin:/usr/local/bin:/usr/bin:$PATH"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

for sock in "$XDG_RUNTIME_DIR"/wayland-[0-9]; do
    if [ -S "$sock" ] && [ ! -L "$sock" ]; then
        export WAYLAND_DISPLAY=$(basename "$sock")
        break
    fi
done
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-1}"

LOCK_FILE="$XDG_RUNTIME_DIR/eww-launch.lock"
exec 9>"$LOCK_FILE"
flock -x 9

LOG="/tmp/eww-launch.log"
EWW="/home/dataraj/.local/bin/eww"
MODE="${1:-full}"

if [[ "$MODE" == "--sync" ]] && "$EWW" ping >/dev/null 2>&1; then
    echo "[$(date)] Syncing Eww windows across monitors ($WAYLAND_DISPLAY)..." >> "$LOG"
else
    exec > "$LOG" 2>&1
    echo "[$(date)] Starting eww multi-monitor launcher..."
    echo "[$(date)] Using WAYLAND_DISPLAY=$WAYLAND_DISPLAY"
    pkill -9 -x eww 2>/dev/null || true
    rm -f "$XDG_RUNTIME_DIR"/eww-server_* 2>/dev/null || true
    sleep 0.25
    "$EWW" daemon &
    ready=false
    for i in {1..50}; do
        if "$EWW" ping >/dev/null 2>&1; then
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
    sleep 0.2
fi

MONITORS=$(hyprctl monitors -j 2>/dev/null | jq -r '.[].name' || echo "eDP-1 HDMI-A-1")
ACTIVE=$("$EWW" active-windows 2>/dev/null || true)

SHOW_SYSMON=$(/usr/bin/python3 -c '
import json, os
p = os.path.expanduser("~/.config/eww/widget_state.json")
try: print("true" if json.load(open(p)).get("show_sysmon", True) else "false")
except Exception: print("true")
')

WINS=()
for mon in $MONITORS; do
    if [ "$mon" = "eDP-1" ]; then
        echo "$ACTIVE" | grep -q "desktop_widgets_edp" || WINS+=("desktop_widgets_edp")
        if [ "$SHOW_SYSMON" = "true" ]; then
            echo "$ACTIVE" | grep -q "sysmon_edp" || WINS+=("sysmon_edp")
        fi
    elif [ "$mon" = "HDMI-A-1" ]; then
        echo "$ACTIVE" | grep -q "desktop_widgets_hdmi" || WINS+=("desktop_widgets_hdmi")
        if [ "$SHOW_SYSMON" = "true" ]; then
            echo "$ACTIVE" | grep -q "sysmon_hdmi" || WINS+=("sysmon_hdmi")
        fi
    fi
done

if [ ${#WINS[@]} -gt 0 ]; then
    "$EWW" open-many "${WINS[@]}" >> "$LOG" 2>&1 || true
fi

# Apply persisted card visibility & theme vars
/usr/bin/python3 -c '
import json, os, subprocess
eww = "/home/dataraj/.local/bin/eww"
p = os.path.expanduser("~/.config/eww/widget_state.json")
st = {}
if os.path.exists(p):
    try: st = json.load(open(p))
    except Exception: pass
args = [eww, "update"]
for k in ("show_clock", "show_quote", "show_todo", "show_music", "show_memo"):
    args.append(f"{k}={\"true\" if st.get(k, True) else \"false\"}")
tf = os.path.expanduser("~/.config/eww/.active_theme")
if os.path.exists(tf):
    args.append(f"active_theme={open(tf).read().strip()}")
subprocess.run(args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
' 2>/dev/null || true
