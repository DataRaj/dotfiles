#!/usr/bin/env bash
# WallpaperSelect.sh — Horizontal Card-Strip picker (Rofi), 120 FPS swww + Wallust + Eww sync
export PATH="/home/dataraj/.local/bin:/home/dataraj/.cargo/bin:/usr/local/bin:/usr/bin:$PATH"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
for sock in "$XDG_RUNTIME_DIR"/wayland-[0-9]; do
    if [ -S "$sock" ] && [ ! -L "$sock" ]; then
        export WAYLAND_DISPLAY=$(basename "$sock")
        break
    fi
done

wallDIR="$HOME/Pictures/wallpapers"
SCRIPTSDIR="$HOME/.config/hypr/scripts"
THUMB_DIR="$HOME/.cache/wall_thumbs"
mkdir -p "$THUMB_DIR"

FPS=120
DEFAULT_TYPE="wave"
DURATION=2
BEZIER=".43,1.19,1,.4"

apply_wallpaper() {
    local selected="$1"
    local trans_type="${2:-$DEFAULT_TYPE}"
    if [[ -z "$selected" ]] || [[ ! -f "$selected" ]]; then
        notify-send "Wallpaper Error" "Image not found: $selected"
        exit 1
    fi

    if pidof swaybg >/dev/null; then
        pkill swaybg
    fi
    swww query >/dev/null 2>&1 || swww-daemon --format xrgb &

    local swww_params="--transition-fps $FPS --transition-type $trans_type --transition-duration $DURATION --transition-bezier $BEZIER"
    if [[ "$trans_type" == "wave" ]]; then
        swww_params="$swww_params --transition-angle 30 --transition-wave 20,20"
    elif [[ "$trans_type" == "grow" ]]; then
        swww_params="$swww_params --transition-pos 0.5,0.5"
    fi

    # 1. Apply 120 FPS transition across ALL connected monitors
    swww img "$selected" $swww_params

    # 2. Sync Lock Screen (.wallpaper_current), Rofi, Wallust colors, and Eww accents
    "$SCRIPTSDIR/WallustSwww.sh" "$selected"

    # 3. Refresh Waybar, SwayNC, and Eww widgets
    "$SCRIPTSDIR/Refresh.sh"

    notify-send "🎨 Wallpaper Applied" "$(basename "$selected") ($trans_type) synced"
}

if [[ "${1:-}" == "--apply" ]] && [[ -n "${2:-}" ]]; then
    apply_wallpaper "$2" "${3:-$DEFAULT_TYPE}"
    exit 0
fi

get_thumb() {
    local src="$1"
    if [[ "$src" == *.gif ]]; then
        printf '%s' "$src"
        return
    fi
    local hash
    hash=$(printf '%s' "$src" | sha1sum | awk '{print $1}')
    local thumb="$THUMB_DIR/$hash.jpg"
    if [[ ! -f "$thumb" ]] || [[ "$src" -nt "$thumb" ]]; then
        magick "${src}[0]" -thumbnail "360x202^" -gravity center -extent 360x202 -quality 88 "$thumb" 2>/dev/null || cp -f "$src" "$thumb" 2>/dev/null || true
    fi
    printf '%s' "$thumb"
}

if pidof rofi >/dev/null; then
    pkill rofi
    exit 0
fi

mapfile -d '' PICS < <(find "${wallDIR}" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.gif" \) -print0 | sort -z)

if [[ ${#PICS[@]} -eq 0 ]]; then
    notify-send "Wallpaper Error" "No wallpapers found in $wallDIR"
    exit 1
fi

RANDOM_PIC="${PICS[$((RANDOM % ${#PICS[@]}))]}"
RANDOM_LABEL="🎲 Random"

declare -A PATH_BY_LABEL
LABELS=()
THUMBS=()

rand_thumb=$(get_thumb "$RANDOM_PIC")
LABELS+=("$RANDOM_LABEL")
THUMBS+=("$rand_thumb")

for pic_path in "${PICS[@]}"; do
    base=$(basename "$pic_path")
    label="${base%.*}"
    if [[ -n "${PATH_BY_LABEL[$label]:-}" ]]; then
        parent=$(basename "$(dirname "$pic_path")")
        label="$label ($parent)"
    fi
    PATH_BY_LABEL["$label"]="$pic_path"
    LABELS+=("$label")
    THUMBS+=("$(get_thumb "$pic_path")")
done

# Stream directly so NUL (\0) bytes are preserved for Rofi icon protocol
stream_menu() {
    local i
    for i in "${!LABELS[@]}"; do
        printf '%s\0icon\x1f%s\n' "${LABELS[$i]}" "${THUMBS[$i]}"
    done
}

choice=$(stream_menu | rofi -i -dmenu -show-icons -p "🖼" -config "$HOME/.config/rofi/config-wallpaper.rasi")
choice=$(printf "%s" "$choice" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')

[[ -z "$choice" ]] && exit 0

if [[ "$choice" == "$RANDOM_LABEL" ]]; then
    SELECTED_PIC="$RANDOM_PIC"
else
    SELECTED_PIC="${PATH_BY_LABEL[$choice]:-}"
fi

apply_wallpaper "$SELECTED_PIC" "$DEFAULT_TYPE"
