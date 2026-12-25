#!/usr/bin/env bash
# Minimize.sh — macOS-style window minimize, smart un-maximize, & Rofi restore
export PATH="/home/dataraj/.local/bin:/usr/local/bin:/usr/bin:$PATH"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

ACTION="${1:-restore}"

minimize_active() {
    local info addr title
    info=$(hyprctl activewindow -j 2>/dev/null)
    addr=$(printf '%s' "$info" | jq -r '.address // empty')
    title=$(printf '%s' "$info" | jq -r '.title // "Window"' | cut -c1-45)
    [[ -z "$addr" ]] && exit 0

    hyprctl dispatch "function()
        for _, w in ipairs(hl.get_windows()) do
            if w.address == '$addr' then
                hl.dispatch(hl.dsp.window.move({ workspace = 'special:minimized', follow = false, window = w }))
                break
            end
        end
    end" >/dev/null 2>&1 || \
        hyprctl dispatch "hl.dsp.window.move({ workspace = 'special:minimized', follow = false })" >/dev/null 2>&1 || true

    notify-send -t 2200 "🪟 Minimized" "$title — Press SUPER + = to restore" >/dev/null 2>&1 || true
}

if [[ "$ACTION" == "smart_down" ]]; then
    fs=$(hyprctl activewindow -j 2>/dev/null | jq -r '.fullscreen // 0')
    if [[ "${fs:-0}" -gt 0 ]]; then
        hyprctl dispatch "hl.dsp.window.fullscreen({ mode = 'maximized', action = 'unset' })" >/dev/null 2>&1 || true
        exit 0
    fi
    minimize_active
    exit 0
fi

if [[ "$ACTION" == "minimize" ]]; then
    minimize_active
    exit 0
fi

# Restore: list minimized windows in Rofi and restore selected to current workspace
cur_ws=$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.id // 1')
mapfile -t LINES < <(hyprctl clients -j 2>/dev/null | jq -r '.[] | select(.workspace.name == "special:minimized") | "\(.address)\t[\(.class)] \(.title)"')

if [[ ${#LINES[@]} -eq 0 ]]; then
    notify-send "🪟 Minimized Windows" "No minimized windows to restore."
    exit 0
fi

if pidof rofi >/dev/null; then
    pkill rofi
    exit 0
fi

declare -A ADDR_MAP
MENU=""
for row in "${LINES[@]}"; do
    addr="${row%%$'\t'*}"
    label="${row#*$'\t'}"
    ADDR_MAP["$label"]="$addr"
    MENU+="$label"$'\n'
done

choice=$(printf "%s" "$MENU" | rofi -i -dmenu -p "🪟 Restore" -config "$HOME/.config/rofi/config-compact.rasi")
[[ -z "$choice" ]] && exit 0

target_addr="${ADDR_MAP[$choice]:-}"
[[ -z "$target_addr" ]] && exit 0

hyprctl dispatch "function()
    for _, w in ipairs(hl.get_windows()) do
        if w.address == '$target_addr' then
            hl.dispatch(hl.dsp.window.move({ workspace = $cur_ws, window = w }))
            break
        end
    end
end" >/dev/null 2>&1 || true
