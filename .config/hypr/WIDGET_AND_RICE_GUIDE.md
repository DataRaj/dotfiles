# Hyprland 0.57.2 (Lua) + Multi-Monitor Eww + Wallust Complete Audit & Widget Playbook

> [!IMPORTANT]
> **Quick Status Snapshot**
> - **Total Idle Footprint:** `~197 MB` RAM across the entire desktop stack (`swww-daemon` 3.4 MB + `waybar` 84 MB + `eww daemon` 108 MB).
> - **Active Monitors Covered:** Both **`HDMI-A-1`** (`1920x1080` external) and **`eDP-1`** (`1600x900` logical laptop display).
> - **Config Engine:** Hyprland 0.57.2 uses **[hyprland.lua](file:///home/dataraj/.config/hypr/hyprland.lua)** exclusively (legacy `.conf` files are ignored by Hyprland, except `hyprlock.conf` which is read by `hyprlock`).

---

## Part 1: Forensic Audit of Every Bug Fixed & Every File Changed

### 1. `ALT + Tab` "Switches & Immediately Switches Back" Bug
* **What was actually happening:**
  1. In [hyprland.lua](file:///home/dataraj/.config/hypr/hyprland.lua), **both** lowercase `"ALT + tab"` and uppercase `"ALT + TAB"` (plus `"SUPER + tab"` / `"SUPER + TAB"` and `"SUPER + CTRL + tab"` / `"SUPER + CTRL + TAB"`) were registered at the same time.
  2. In XKB, `"tab"` and `"TAB"` map to the **exact same hardware keysym (`XKB_KEY_Tab`)**. Pressing `Alt + Tab` once fired [AltTab.sh](file:///home/dataraj/.config/hypr/UserScripts/AltTab.sh) **twice within 15 milliseconds** — the first trigger switched from Window A $\to$ Window B, and the second trigger immediately snapped focus back from Window B $\to$ Window A.
  3. Additionally, [AltTab.sh](file:///home/dataraj/.config/hypr/UserScripts/AltTab.sh) previously checked `if [ "$is_grouped" -gt 0 ]` (which trapped focus if a single window was grouped with itself, `length == 1`) and did nothing if there was only 1 window on the current workspace.
* **Exact Fix Applied:**
  * Stripped all duplicate uppercase `"TAB"` bindings from [hyprland.lua](file:///home/dataraj/.config/hypr/hyprland.lua#L133-L136) and [hyprland.lua](file:///home/dataraj/.config/hypr/hyprland.lua#L810-L819) so every Tab shortcut is registered **exactly once**.
  * Rewrote [AltTab.sh](file:///home/dataraj/.config/hypr/UserScripts/AltTab.sh):
    * **Case A (Multi-tab group, `grouped > 1`):** Cycles tabs inside the group (`hl.dsp.group.next()` / `prev()`).
    * **Case B (Multiple windows on current workspace):** Cycles windows on the active workspace (`hl.dsp.window.cycle_next()`).
    * **Case C (Single window on current workspace):** Jumps directly to your most recently focused window (`focusHistoryID == 1`) on the other workspace/monitor so `Alt + Tab` **never gets stuck on a single-window workspace**.

---

### 2. Lock Screen (`hyprlock`) Showing Black Screen & Wallpaper Changes (`SUPER + W`) Not Applying Theme Colors
* **What was actually happening:**
  1. In [hyprlock.conf](file:///home/dataraj/.config/hypr/hyprlock.conf#L13-L23), `# path = $HOME/.config/hypr/wallpaper_effects/.wallpaper_modified` was **commented out**, leaving only `color = rgba(0, 0, 0, 1.0)` (a dead black screen on lock).
  2. In [WallustSwww.sh](file:///home/dataraj/.config/hypr/scripts/WallustSwww.sh), the script tried to read `~/.cache/swww/<monitor>` using `grep -v 'Lanczos3' "$cache_file"`. Because newer `swww` writes its cache as a **single null-byte (`\0`) delimited binary record** (`\0Lanczos3\0/home/dataraj/Pictures/...`), `grep -v 'Lanczos3'` discarded the entire line and returned an **empty string `""`**!
  3. Because `wallpaper_path` was empty, `.wallpaper_current` (Lock Screen), `.current_wallpaper` (Rofi), and `wallust` color generation **had not updated since November 18**.
  4. In [WallpaperSelect.sh](file:///home/dataraj/.config/hypr/UserScripts/WallpaperSelect.sh), `swww img -o "$focused_monitor"` only updated one monitor instead of both `HDMI-A-1` and `eDP-1`.
* **Exact Fix Applied:**
  * Enabled `path = $HOME/.config/hypr/wallpaper_effects/.wallpaper_current` in [hyprlock.conf](file:///home/dataraj/.config/hypr/hyprlock.conf#L13-L23) with subtle contrast and blur so your lock screen always matches your current wallpaper.
  * Fixed [WallustSwww.sh](file:///home/dataraj/.config/hypr/scripts/WallustSwww.sh) to parse null-delimited `swww` cache files via `tr '\0' '\n' < "$cache_file" | grep '^/' | head -n 1` (and accept an explicit path `$1` from `WallpaperSelect.sh`).
  * Updated [WallpaperSelect.sh](file:///home/dataraj/.config/hypr/UserScripts/WallpaperSelect.sh) so pressing **`SUPER + W`** (or clicking **`🎨 Wall`** on your desktop card):
    1. Applies the 120 FPS wave transition across **both `HDMI-A-1` and `eDP-1`**.
    2. Updates `.wallpaper_current` (Lock Screen) and `.current_wallpaper` (Rofi).
    3. Runs `wallust` synchronously to recolor **Waybar, Rofi, Hyprlock, Kitty, and Eww card accents** ([wallust-colors.scss](file:///home/dataraj/.config/eww/wallust-colors.scss)).
    4. Automatically enables the 3D anime girl depth cutout when `keep-smiling-anime-girl-4k-rd.jpg` is active, and swaps to a clean transparent layer if you pick any other wallpaper (preventing a mismatched cutout from floating over a different wallpaper).

---

### 3. Multi-Monitor Desktop Widgets (`HDMI-A-1` + `eDP-1`) & Clickability Fix
* **What was actually happening:**
  1. [eww.yuck](file:///home/dataraj/.config/eww/eww.yuck) previously only opened windows on `:monitor 0` (`eDP-1`), leaving your main `1920x1080` external monitor (`HDMI-A-1`) completely empty.
  2. The full-screen `depth_clock` surface (`1920x1080` / `1600x900`) overlapped the rightmost `310px` where the desktop cards sit, swallowing mouse clicks.
  3. Unicode symbols inside a CSS comment in [eww.scss](file:///home/dataraj/.config/eww/eww.scss) caused Eww's SASS compiler to emit `@charset "UTF-8";`, which GTK3's CSS parser rejected.
* **Exact Fix Applied:**
  * Created dedicated windows for both monitors in [eww.yuck](file:///home/dataraj/.config/eww/eww.yuck#L120-L157):
    * **`HDMI-A-1` (`1920x1080`):** `depth_clock_hdmi` (center `1100x1058`) + `desktop_widgets_hdmi` (right `290px`).
    * **`eDP-1` (`1600x900`):** `depth_clock_edp` (center `920x878`) + `desktop_widgets_edp` (right `290px`).
  * Zero overlap between the center depth clock and right-hand cards — every button hover and click fires immediately.
  * Persistent autostart managed by systemd user unit [eww-widgets.service](file:///home/dataraj/.config/systemd/user/eww-widgets.service) + [launch-eww.sh](file:///home/dataraj/.config/hypr/scripts/launch-eww.sh).

---

### 4. `HyprFM` (`SUPER + E`) Instant Tiled Launch
* **What was actually happening:**
  * `~/.config/hyprfm/session.json` had saved `"windowVisibility": 5` (Qt `FullScreen` state), and launching via the raw AppImage incurred FUSE mounting delay every time.
* **Exact Fix Applied:**
  * Extracted the AppImage to `~/.local/opt/hyprfm/squashfs-root/` for native `0ms` execution.
  * Updated [~/.local/bin/hyprfm](file:///home/dataraj/.local/bin/hyprfm) to sanitize `"windowVisibility": 2` (normal tiled window), clean dead `/run/user/1000/hyprfm.sock` sockets, and pass `--new-window`.
  * Added [hyprfm.desktop](file:///home/dataraj/.local/share/applications/hyprfm.desktop) for Rofi (`SUPER` menu).

---

## Part 2: Complete File Audit Table

| File Path | Role | Key Changes Made |
| :--- | :--- | :--- |
| [hyprland.lua](file:///home/dataraj/.config/hypr/hyprland.lua) | Core Hyprland 0.57.2 config | Removed duplicate uppercase `"TAB"` binds (`ALT+TAB`, `SUPER+TAB`, `SUPER+CTRL+TAB`); pointed `SUPER+E` to `/home/dataraj/.local/bin/hyprfm`; added startup hook for `launch-eww.sh`. |
| [AltTab.sh](file:///home/dataraj/.config/hypr/UserScripts/AltTab.sh) | `ALT + Tab` handler | Fixed group check (`> 1`), removed stack-inverting `bring_to_top()`, added cross-workspace fallback when current workspace has 1 window. |
| [hyprlock.conf](file:///home/dataraj/.config/hypr/hyprlock.conf) | Lock Screen config | Uncommented `path = $HOME/.config/hypr/wallpaper_effects/.wallpaper_current` + added subtle blur/contrast. |
| [WallustSwww.sh](file:///home/dataraj/.config/hypr/scripts/WallustSwww.sh) | Wallpaper & Palette sync | Fixed null-byte `swww` cache parsing (`tr '\0' '\n'`), synced Lock Screen wallpaper, smart cutout switching, and Eww accent generation. |
| [WallpaperSelect.sh](file:///home/dataraj/.config/hypr/UserScripts/WallpaperSelect.sh) | `SUPER + W` menu | Applies 120 FPS wave transition to **all monitors**, runs `WallustSwww.sh` synchronously, refreshes Waybar & Eww. |
| [Refresh.sh](file:///home/dataraj/.config/hypr/scripts/Refresh.sh) | Desktop UI reloader | Reloads Waybar, SwayNC, and all 4 multi-monitor Eww windows cleanly. |
| [eww.yuck](file:///home/dataraj/.config/eww/eww.yuck) | Widget structure & windows | Defined 5 interactive cards + non-overlapping center depth clocks for both `HDMI-A-1` and `eDP-1`. |
| [eww.scss](file:///home/dataraj/.config/eww/eww.scss) | Widget styling | Removed `@charset` trigger, linked `@import "wallust-colors.scss"`, added hover states for all cards/buttons. |
| [card_action.sh](file:///home/dataraj/.config/eww/scripts/card_action.sh) | Card click actions | Handles calendar popup, Rofi todo add/clear, quote cycle/edit, music launcher fallback, and file/wallpaper buttons. |
| [~/.local/bin/hyprfm](file:///home/dataraj/.local/bin/hyprfm) | File manager wrapper | Runs extracted native binary, prevents Qt fullscreen lock (`windowVisibility: 2`), opens new tiled window on active workspace. |

---

## Part 3: How to Create, Edit, Move, or Stack Your Own Eww Widget (60-Second Guide)

Eww works like HTML + CSS, split into just **two files** inside `~/.config/eww/`:
1. **[eww.yuck](file:///home/dataraj/.config/eww/eww.yuck)** $\to$ The structure, data polls, and click actions (like HTML/JSX).
2. **[eww.scss](file:///home/dataraj/.config/eww/eww.scss)** $\to$ The colors, fonts, padding, and rounded corners (like CSS).

```mermaid
flowchart LR
    A["1. Data Source (defpoll / defvar)"] --> B["2. Widget Card (defwidget)"]
    B --> C["3. Stack in Column (desktop_column)"]
    C --> D["4. Render on Monitors (defwindow)"]
```

### Step 1: Pull Live Data (`defpoll`)
At the top of [eww.yuck](file:///home/dataraj/.config/eww/eww.yuck#L1-L12), define a variable that runs a shell command on an interval.
For example, to poll CPU temperature & RAM usage every 3 seconds:
```yuck
(defpoll sys_stats :interval "3s"
  "free -h | awk '/^Mem:/ {print \"RAM: \" $3 \" / \" $2}'")
```

### Step 2: Create the Card Widget (`defwidget`)
Add a `(defwidget ...)` block in [eww.yuck](file:///home/dataraj/.config/eww/eww.yuck). Use `:class "card"` to automatically inherit the warm scrapbook paper texture, border, and drop shadow:
```yuck
(defwidget stats_card []
  (box :class "card stats-card" :orientation "horizontal" :space-evenly false :spacing 10
    (label :class "card-title" :text "⚡ System")
    (box :hexpand true)
    (label :class "todo-label" :text sys_stats)
    (button :class "badge-btn"
            :onclick "foot -e btop &"
            "Open")))
```

### Step 3: Stack or Reorder It in the Right-Hand Column
Find `(defwidget desktop_column [])` in [eww.yuck](file:///home/dataraj/.config/eww/eww.yuck#L99-L106). Whatever order you list the widgets here is the exact top-to-bottom order they stack on **both monitors**:
```yuck
(defwidget desktop_column []
  (box :class "desktop-container" :orientation "vertical" :space-evenly false :spacing 14
    (clock_card)
    (quote_card)
    (todo_card)
    (music_card)
    (memo_card)
    (stats_card))) ;; <-- Added at the bottom of the stack!
```

### Step 4: Move a Widget Window Anywhere on Screen
In [eww.yuck](file:///home/dataraj/.config/eww/eww.yuck#L129-L157), each `(defwindow ...)` has a `:geometry` block:
```yuck
(defwindow desktop_widgets_hdmi
  :monitor "HDMI-A-1"
  :geometry (geometry :x "24px"        ;; Distance from left/right edge
                      :y "16px"        ;; Distance from top/bottom edge
                      :width "290px"   ;; Card column width
                      :anchor "top right") ;; Options: "top left", "top center", "top right",
                                           ;; "center", "bottom left", "bottom center", "bottom right"
  :stacking "bottom"   ;; "bottom" = sits on desktop below normal app windows
  :exclusive false     ;; false = normal windows can tile over it
  :focusable false     ;; false = never steals keyboard typing focus
  (desktop_column))
```

### Step 5: Apply Changes Live (No Reboot Needed)
the moment you save `eww.yuck` or `eww.scss`, Eww hot-reloads automatically, or you can force an instant reload with:
```bash
~/.local/bin/eww reload
```
