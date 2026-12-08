#!/usr/bin/env bash
# WallustSwww.sh — Sync current swww wallpaper to Lock Screen (hyprlock), Rofi, Wallust, Waybar & Eww
export PATH="/home/dataraj/.local/bin:/home/dataraj/.cargo/bin:/usr/local/bin:/usr/bin:$PATH"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
for sock in "$XDG_RUNTIME_DIR"/wayland-[0-9]; do
    if [ -S "$sock" ] && [ ! -L "$sock" ]; then
        export WAYLAND_DISPLAY=$(basename "$sock")
        break
    fi
done

cache_dir="$HOME/.cache/swww"
wallpaper_path="${1:-}"

# If no explicit path passed, parse null-delimited swww cache file cleanly
if [ -z "$wallpaper_path" ] || [ ! -f "$wallpaper_path" ]; then
    current_monitor=$(hyprctl monitors -j 2>/dev/null | jq -r '.[] | select(.focused == true) | .name' | head -n 1)
    [ -z "$current_monitor" ] && current_monitor="HDMI-A-1"
    cache_file="$cache_dir/$current_monitor"
    if [ ! -f "$cache_file" ]; then
        cache_file=$(ls -t "$cache_dir"/* 2>/dev/null | head -n 1)
    fi
    if [ -f "$cache_file" ]; then
        wallpaper_path=$(tr '\0' '\n' < "$cache_file" | grep '^/' | head -n 1)
    fi
fi

if [ -z "$wallpaper_path" ] || [ ! -f "$wallpaper_path" ]; then
    echo "ERROR: Could not resolve current wallpaper path."
    exit 1
fi

echo "Syncing wallpaper: $wallpaper_path"

# 1. Update Lock Screen (.wallpaper_current & .wallpaper_modified) & Rofi preview
mkdir -p "$HOME/.config/hypr/wallpaper_effects" "$HOME/.config/rofi"
cp -f "$wallpaper_path" "$HOME/.config/hypr/wallpaper_effects/.wallpaper_current"
cp -f "$wallpaper_path" "$HOME/.config/hypr/wallpaper_effects/.wallpaper_modified"
ln -sf "$wallpaper_path" "$HOME/.config/rofi/.current_wallpaper"

# 2. Smart Depth Cutout Sync (only display anime girl cutout when matching wallpaper is active)
DEPTH_DIR="$HOME/.config/eww/depth"
if [[ "$wallpaper_path" == *"keep-smiling-anime-girl"* ]]; then
    cp -f "$DEPTH_DIR/cutout_hdmi_girl.png" "$DEPTH_DIR/cutout_hdmi_center.png" 2>/dev/null || true
    cp -f "$DEPTH_DIR/cutout_edp_girl.png" "$DEPTH_DIR/cutout_edp_center.png" 2>/dev/null || true
else
    # Use transparent overlay so the giant depth clock renders cleanly on any new wallpaper
    if [ ! -f "$DEPTH_DIR/transparent.png" ]; then
        magick -size 10x10 xc:none "$DEPTH_DIR/transparent.png" 2>/dev/null || true
    fi
    cp -f "$DEPTH_DIR/transparent.png" "$DEPTH_DIR/cutout_hdmi_center.png" 2>/dev/null || true
    cp -f "$DEPTH_DIR/transparent.png" "$DEPTH_DIR/cutout_edp_center.png" 2>/dev/null || true
fi

# 3. Run Wallust synchronously so Waybar, Rofi, Kitty, and Hyprlock colors update before Refresh
if command -v wallust >/dev/null 2>&1; then
    wallust run "$wallpaper_path" -s >/dev/null 2>&1 || true
fi

# 4. Sync Wallust accent color into Eww desktop widgets (wallust-colors.scss)
HYPR_WALLUST="$HOME/.config/hypr/wallust/wallust-hyprland.conf"
if [ -f "$HYPR_WALLUST" ]; then
    ACCENT=$(grep -E '^\$color12\s*=' "$HYPR_WALLUST" | sed -E 's/.*rgb\(([0-9A-Fa-f]{6})\).*/#\1/' | head -n 1)
    ACCENT2=$(grep -E '^\$color4\s*=' "$HYPR_WALLUST" | sed -E 's/.*rgb\(([0-9A-Fa-f]{6})\).*/#\1/' | head -n 1)
    [ -z "$ACCENT" ] && ACCENT="#d97762"
    [ -z "$ACCENT2" ] && ACCENT2="#b8563f"
    cat << EOF > "$HOME/.config/eww/wallust-colors.scss"
\$wall_accent: $ACCENT;
\$wall_accent_dark: $ACCENT2;
EOF
fi
