#!/usr/bin/env bash
# CloseWindow.sh — When closing a foot window via SUPER+Q, kill its attached tmux session (if sole client) so panes & gopls don't linger
export PATH="/home/dataraj/.local/bin:/usr/local/bin:/usr/bin:$PATH"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

win_json=$(hyprctl activewindow -j 2>/dev/null)
win_pid=$(printf '%s' "$win_json" | jq -r '.pid // empty')
win_class=$(printf '%s' "$win_json" | jq -r '.class // empty')

if [[ "$win_class" == "foot" ]] && [[ -n "$win_pid" ]] && command -v tmux >/dev/null 2>&1; then
    while IFS=' ' read -r cpid sess; do
        [[ -z "$cpid" || -z "$sess" ]] && continue
        p="$cpid"
        while [[ -n "$p" && "$p" -gt 1 ]]; do
            if [[ "$p" == "$win_pid" ]]; then
                # Only kill the session if this foot window is the sole attached client
                client_count=$(tmux list-clients -t "$sess" 2>/dev/null | wc -l)
                if [[ "${client_count:-0}" -le 1 ]]; then
                    tmux kill-session -t "$sess" 2>/dev/null || true
                fi
                break 2
            fi
            p=$(ps -o ppid= -p "$p" 2>/dev/null | tr -d '[:space:]')
        done
    done < <(tmux list-clients -F '#{client_pid} #{session_name}' 2>/dev/null || true)
fi

hyprctl dispatch "hl.dsp.window.close()" >/dev/null 2>&1 || true
