#!/usr/bin/env bash
# AltTab.sh — reliable window & group-tab switcher for Hyprland 0.57.2 (Lua)
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
for sock in "$XDG_RUNTIME_DIR"/wayland-[0-9]; do
    if [ -S "$sock" ] && [ ! -L "$sock" ]; then
        export WAYLAND_DISPLAY=$(basename "$sock")
        break
    fi
done

direction="${1:-f}"

# 1. Check if active window is in a multi-tab group (> 1 window in group)
active_json=$(hyprctl activewindow -j 2>/dev/null)
group_len=$(echo "$active_json" | jq '.grouped | length' 2>/dev/null || echo 0)

if [ "${group_len:-0}" -gt 1 ]; then
    if [ "$direction" = "b" ]; then
        hyprctl dispatch "hl.dsp.group.prev()" >/dev/null 2>&1
    else
        hyprctl dispatch "hl.dsp.group.next()" >/dev/null 2>&1
    fi
    exit 0
fi

# 2. Check how many windows exist on the current workspace
ws_id=$(echo "$active_json" | jq '.workspace.id' 2>/dev/null || echo -1)
ws_win_count=$(hyprctl clients -j 2>/dev/null | jq "[.[] | select(.workspace.id == $ws_id and .mapped == true and .hidden == false)] | length" 2>/dev/null || echo 0)

if [ "${ws_win_count:-0}" -gt 1 ]; then
    # Multiple windows on the same workspace: cycle between them
    if [ "$direction" = "b" ]; then
        hyprctl dispatch "hl.dsp.window.cycle_next('prev')" >/dev/null 2>&1
    else
        hyprctl dispatch "hl.dsp.window.cycle_next()" >/dev/null 2>&1
    fi
else
    # Only 1 window on this workspace: jump to the most recently focused window on another workspace
    prev_ws=$(hyprctl clients -j 2>/dev/null | jq -r '.[] | select(.focusHistoryID == 1 and .workspace.id > 0) | .workspace.id' | head -n 1)
    if [ -n "$prev_ws" ] && [ "$prev_ws" != "null" ]; then
        hyprctl dispatch "hl.dsp.focus({ workspace = $prev_ws })" >/dev/null 2>&1
    else
        hyprctl dispatch "hl.dsp.window.cycle_next()" >/dev/null 2>&1
    fi
fi
