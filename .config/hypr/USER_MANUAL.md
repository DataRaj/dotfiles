# Hyprland 0.57.2 + Rice Pro User Manual

Your desktop runs a clean, minimal, Lua-driven Hyprland 0.57.2 stack (`hyprland.lua` + `swww` + `waybar` + `swaync` + `eww` + `rofi` + `wallust`), with **zero background shell bloat**.

---

## 1. Architecture Overview

| Component | Config / Script | Role |
| :--- | :--- | :--- |
| Compositor | `~/.config/hypr/hyprland.lua` | Single Lua source of truth (binds, monitors, rules, animations, startup) |
| Wallpaper Studio | `~/.config/hypr/UserScripts/WallpaperGallery.py` | **SUPER + W** — GTK4 + Libadwaita gallery, search, folder filters, live preview, transition picker |
| Quick Wallpaper Strip | `~/.config/hypr/UserScripts/WallpaperSelect.sh` | **SUPER + ALT + W** — Rofi horizontal 5-card strip (`~/.config/rofi/config-wallpaper.rasi`) |
| Theme Sync | `~/.config/hypr/scripts/WallustSwww.sh` | Syncs wallpaper → `hyprlock`, `rofi`, `waybar`, `kitty`, `eww` accents |
| Desktop Widgets | `~/.config/eww/` (`eww.yuck`, `eww.scss`, `themes/*.scss`) | Right-side cards (`clock`, `quote`, `todo`, `music`, `memo`) + bottom-left `sysmon` (65% opacity) |
| Exposé (3-Finger Up) | `sandwichfarm/hyprexpo` via `hyprpm` | Native C++ compositor workspace/window overview (`0` extra daemons) |

---

## 2. Wallpapers & Live Palette Sync

| Shortcut / Trigger | Action |
| :--- | :--- |
| **`SUPER + W`** (or **`🎨 Wall`** on Memo card) | Opens **GTK4 Wallpaper Studio** (folder pills, search, full preview, 120 FPS transition selector) |
| **`SUPER + ALT + W`** | Opens **Rofi Horizontal Card-Strip** (instant 1-row quick switcher) |
| **`SUPER + SHIFT + W`** | Opens Wallpaper Effects (`WallpaperEffects.sh`) |
| **`CTRL + ALT + W`** | Random wallpaper with 120 FPS `wave` transition |

**Customize transitions or thumbnails:**
- Default Rofi strip transition (`wave`, `grow`, `wipe`, `fade`, `random`) is set via `DEFAULT_TYPE` in `~/.config/hypr/UserScripts/WallpaperSelect.sh`.
- Cached thumbnails live in `~/.cache/wall_thumbs/`. Delete that directory anytime to regenerate cleanly.

---

## 3. macOS-Level Smoothness: `hyprexpo` (3-Finger Up Exposé) & Smooth Bars

### A. Installing `hyprexpo` for Hyprland 0.57.2
`hyprland.lua` already has the `plugin.hyprexpo` config, `SUPER + A` toggle, and **3-finger swipe up (`on`) / down (`off`)** gestures wired safely. Because building Hyprland plugins requires root/headers once, run these 4 commands in your terminal:

```bash
sudo dnf install hyprwayland-scanner-devel cpio cmake gcc-c++ meson ninja-build
hyprpm update
hyprpm add https://github.com/sandwichfarm/hyprexpo
hyprpm enable hyprexpo
hyprpm reload
```

Verify it loaded cleanly:
```bash
hyprctl plugin list
hyprctl configerrors
```

**Tuning `hyprexpo` in `~/.config/hypr/hyprland.lua` (`plugin.hyprexpo`):**
- `columns = 3` — grid width (`2` for 2×2 big cards, `3` for 3×2/3×3)
- `gap_size = 6` — gap between workspace thumbnails
- `workspace_method = "center current"` — centers the current workspace (`"first 1"` always starts at workspace 1)
- `gesture_distance = 300` — trackpad swipe travel distance (`200` feels snappier)
- **Fallback / Keyboard toggle:** **`SUPER + A`** toggles Exposé anytime.

*(After any future `dnf upgrade hyprland`, run `hyprpm update && hyprpm reload` so the plugin rebuilds for the new Hyprland ABI.)*

### B. Smooth Top Bar Options (Minimal RAM)

1. **Waybar (currently active, 0 extra RAM):**
   - Already tuned with `~/.config/waybar/style/[Extra] Modern-Combined - Transparent.css`.
   - To make workspace pills glide like macOS/Quickshell without extra RAM, add CSS transitions in your Waybar CSS (`transition: all 0.2s cubic-bezier(0.25, 1, 0.5, 1);`) and blur in `hyprland.lua` (`hl.layer_rule({ name = "waybar-blur", match = { namespace = "^waybar$" }, blur = true, ignore_alpha = 0.2 })`).
2. **Rust + Iced (`ashell`, ~25–40 MB RAM, GPU-animated):**
   - Pure Rust + Iced bar built specifically for Hyprland; smooth hardware-accelerated animations out of the box:
     ```bash
     cargo install --git https://github.com/MalpenZibo/ashell
     ```
3. **Rust + GTK4 (`ironbar`, ~35–55 MB RAM, multi-threaded):**
   - Multi-threaded async bar (background scripts never stutter UI) with hot-reload CSS + Lua:
     ```bash
     sudo dnf install gtk4-devel gtk4-layer-shell-devel
     cargo install ironbar
     ```

---

## 4. Modifying `hyprland.lua` Like a Pro

Every section in `~/.config/hypr/hyprland.lua` is grouped cleanly:

- **Add a Keybind:**
  ```lua
  hl.bind(mainMod .. " + T", hl.dsp.exec_cmd("foot"))
  ```
- **Add a Floating Window Rule (e.g. floating `foot` or Firefox PiP):**
  ```lua
  hl.window_rule({
      match = { class = "^(foot-float)$" },
      float = true,
      center = true,
      size = "920 560",
      opacity = "0.90 0.85",
  })
  ```
- **Floating Tabbed Groups (any app: `foot`, Firefox, etc.):**
  - `SUPER + G` toggles tabbed grouping on the active window.
  - `SUPER + SHIFT + F` floats/unfloats the grouped window.
  - `SUPER + CTRL + Tab` / `SUPER + CTRL + SHIFT + Tab` switches tabs inside the group.
- **Edit Quickly & Check for Errors:**
  - Press **`SUPER + J`** (`QuickEdit.sh`) to jump straight to `hyprland.lua`, `eww.yuck`, `eww.scss`, or `waybar/config`.
  - Press **`SUPER + SHIFT + K`** (`KeyBinds.sh`) to search all active keybinds in Rofi.
  - Always test Lua syntax & Hyprland load after edits:
    ```bash
    luac -p ~/.config/hypr/hyprland.lua && hyprctl reload && hyprctl configerrors
    ```

---

## 5. Eww Widgets & Themes (`~/.config/eww/`)

See `~/.config/eww/GUIDE.md` for full widget & theme customization:
- **Switch Theme Live:** Click `🌓 paper` on the Memo card or run `~/.config/eww/scripts/theme.sh [paper|obsidian|glass|wallust|cycle]`.
- **Opacity:** Controlled by `$card_opacity: 0.65;` in `~/.config/eww/themes/*.scss`.
- **Floating Mini-Btop Widget (`sysmon_*`):** Polls `/proc/meminfo`, `/proc/stat`, temp, and top 3 memory consumers via `~/.config/eww/scripts/sysmon.py`.
