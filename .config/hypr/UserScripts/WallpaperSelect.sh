#!/usr/bin/env bash
# WallpaperSelect.sh — Select wallpaper (SUPER + W), apply 120 FPS wave transition to ALL monitors, sync Lock Screen & Wallust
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

FPS=120
TYPE="wave"
DURATION=2
BEZIER=".43,1.19,1,.4"
SWWW_PARAMS="--transition-fps $FPS --transition-type $TYPE --transition-duration $DURATION --transition-bezier $BEZIER --transition-angle 30 --transition-wave 20,20"

if pidof swaybg >/dev/null; then
    pkill swaybg
fi

mapfile -d '' PICS < <(find "${wallDIR}" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.gif" \) -print0)

RANDOM_PIC="${PICS[$((RANDOM % ${#PICS[@]}))]}"
RANDOM_PIC_NAME=". random"
rofi_command="rofi -i -show -dmenu -config ~/.config/rofi/config-wallpaper.rasi"

menu() {
    IFS=$'\n' sorted_options=($(sort <<<"${PICS[*]}"))
    printf "%s\x00icon\x1f%s\n" "$RANDOM_PIC_NAME" "$RANDOM_PIC"
    for pic_path in "${sorted_options[@]}"; do
        pic_name=$(basename "$pic_path")
        if [[ ! "$pic_name" =~ \.gif$ ]]; then
            printf "%s\x00icon\x1f%s\n" "$(echo "$pic_name" | cut -d. -f1)" "$pic_path"
        else
            printf "%s\n" "$pic_name"
        fi
    done
}

swww query >/dev/null 2>&1 || swww-daemon --format xrgb &

if pidof rofi >/dev/null; then
    pkill rofi
    exit 0
fi

choice=$(menu | $rofi_command)
choice=$(echo "$choice" | xargs)
RANDOM_PIC_NAME=$(echo "$RANDOM_PIC_NAME" | xargs)

if [[ -z "$choice" ]]; then
    exit 0
fi

SELECTED_PIC=""
if [[ "$choice" == "$RANDOM_PIC_NAME" ]]; then
    SELECTED_PIC="$RANDOM_PIC"
else
    for i in "${!PICS[@]}"; do
        filename=$(basename "${PICS[$i]}")
        if [[ "$filename" == "$choice"* ]]; then
            SELECTED_PIC="${PICS[$i]}"
            break
        fi
    done
fi

if [[ -z "$SELECTED_PIC" ]] || [[ ! -f "$SELECTED_PIC" ]]; then
    notify-send "Wallpaper Error" "Image not found: $choice"
    exit 1
fi

# 1. Apply 120 FPS wave transition across ALL connected monitors (HDMI-A-1 + eDP-1)
swww img "$SELECTED_PIC" $SWWW_PARAMS

# 2. Sync Lock Screen (.wallpaper_current), Rofi, Wallust colors, and Eww accents synchronously
"$SCRIPTSDIR/WallustSwww.sh" "$SELECTED_PIC"

# 3. Refresh Waybar, SwayNC, and Eww widgets
"$SCRIPTSDIR/Refresh.sh"

notify-send "🎨 Theme & Wallpaper Applied" "$(basename "$SELECTED_PIC") synced to Desktop, Lock Screen & Widgets"
