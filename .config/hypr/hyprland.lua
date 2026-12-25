-- Hyprland 0.57.2 Configuration (Lua)
-- Production-grade, minimal, no legacy .conf bloat

local HOME = os.getenv("HOME")
local mainMod = "SUPER"
local term = "foot"
local files = HOME .. "/.local/bin/hyprfm"
local scriptsDir = HOME .. "/.config/hypr/scripts"
local UserScripts = HOME .. "/.config/hypr/UserScripts"

-- ── Core & Window Controls ────────────────────────────────────────────────────
hl.bind("CTRL + ALT + Delete", hl.dsp.exit())
hl.bind("CTRL + ALT + L", hl.dsp.exec_cmd(scriptsDir .. "/LockScreen.sh"))
hl.bind("CTRL + ALT + P", hl.dsp.exec_cmd(scriptsDir .. "/Wlogout.sh"))

hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(term))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(files))
hl.bind(mainMod .. " + Q", function()
    local w = hl.get_active_window()
    if w and w.class == "foot" then
        hl.dispatch(hl.dsp.exec_cmd(scriptsDir .. "/CloseWindow.sh"))
    else
        hl.dispatch(hl.dsp.window.close())
    end
end)
hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.exec_cmd(scriptsDir .. "/KillActiveProcess.sh"))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
hl.bind(mainMod .. " + CTRL + F", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + ALT + F", function()
    local ws = hl.get_active_workspace()
    if ws then
        for _, w in ipairs(hl.get_workspace_windows(ws)) do
            hl.dispatch(hl.dsp.window.float({ action = "toggle", window = w }))
        end
    end
end)
hl.bind(mainMod .. " + ALT + O", hl.dsp.exec_cmd("hyprctl setprop active opaque toggle"))

-- ── Launcher, Wallpapers & Utilities ──────────────────────────────────────────
hl.bind("SUPER_L", hl.dsp.exec_cmd("pkill rofi || rofi -show drun -modi drun,filebrowser,run,window"), { release = true })
hl.bind(mainMod .. " + S", hl.dsp.exec_cmd(scriptsDir .. "/RofiSearch.sh"))
hl.bind(mainMod .. " + ALT + E", hl.dsp.exec_cmd(scriptsDir .. "/RofiEmoji.sh"))
hl.bind(mainMod .. " + ALT + C", hl.dsp.exec_cmd(UserScripts .. "/RofiCalc.sh"))
hl.bind(mainMod .. " + ALT + V", hl.dsp.exec_cmd(scriptsDir .. "/ClipManager.sh"))

-- Wallpapers: SUPER+W (GTK4 Wallpaper Studio), SUPER+ALT+W (Rofi Horizontal Strip)
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd(UserScripts .. "/WallpaperGallery.py"))
hl.bind(mainMod .. " + ALT + W", hl.dsp.exec_cmd(UserScripts .. "/WallpaperSelect.sh"))
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd(UserScripts .. "/WallpaperEffects.sh"))
hl.bind("CTRL + ALT + W", hl.dsp.exec_cmd(UserScripts .. "/WallpaperRandom.sh"))

-- Desktop Controls, Help & Reload
hl.bind(mainMod .. " + H", hl.dsp.exec_cmd(scriptsDir .. "/KeyHints.sh"))
hl.bind(mainMod .. " + SHIFT + K", hl.dsp.exec_cmd(scriptsDir .. "/KeyBinds.sh"))
hl.bind(mainMod .. " + J", hl.dsp.exec_cmd(UserScripts .. "/QuickEdit.sh"))
hl.bind(mainMod .. " + ALT + R", hl.dsp.exec_cmd(scriptsDir .. "/Refresh.sh"))
hl.bind(mainMod .. " + SHIFT + B", hl.dsp.exec_cmd(scriptsDir .. "/ChangeBlur.sh"))
hl.bind(mainMod .. " + SHIFT + G", hl.dsp.exec_cmd(scriptsDir .. "/GameMode.sh"))
hl.bind(mainMod .. " + ALT + L", hl.dsp.exec_cmd(scriptsDir .. "/ChangeLayout.sh"))
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("swaync-client -t -sw"))
hl.bind(mainMod .. " + SHIFT + O", hl.dsp.exec_cmd(UserScripts .. "/ZshChangeTheme.sh"))
hl.bind("ALT_L + SHIFT_L", hl.dsp.exec_cmd(scriptsDir .. "/SwitchKeyboardLayout.sh"), { non_consuming = true })

-- Waybar
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("pkill -SIGUSR1 waybar"))
hl.bind(mainMod .. " + CTRL + B", hl.dsp.exec_cmd(scriptsDir .. "/WaybarStyles.sh"))
hl.bind(mainMod .. " + ALT + B", hl.dsp.exec_cmd(scriptsDir .. "/WaybarLayout.sh"))

-- ── Window Picker (Zero-RAM Rofi) + Floating/Minimize + Scratchpads ──────────
hl.bind(mainMod .. " + A", hl.dsp.exec_cmd("pkill rofi || rofi -show window"))
hl.bind(mainMod .. " + minus", hl.dsp.exec_cmd(scriptsDir .. "/Minimize.sh minimize"))
hl.bind(mainMod .. " + equal", hl.dsp.exec_cmd(scriptsDir .. "/Minimize.sh restore"))
hl.bind(mainMod .. " + SHIFT + equal", hl.dsp.workspace.toggle_special("minimized"))
hl.bind(mainMod .. " + SHIFT + Return", hl.dsp.exec_cmd("pypr toggle term"))
hl.bind(mainMod .. " + Z", hl.dsp.exec_cmd("pypr zoom"))

local floating_workspaces = {}

local function toggle_floating_workspace()
    local ws = hl.get_active_workspace()
    if not ws then return end
    local on = not floating_workspaces[ws.id]
    floating_workspaces[ws.id] = on
    for _, w in ipairs(hl.get_workspace_windows(ws)) do
        if (on and not w.floating) or (not on and w.floating) then
            hl.dispatch(hl.dsp.window.float({ action = "toggle", window = w }))
        end
    end
    hl.dispatch(hl.dsp.exec_cmd("notify-send '🪟 Desktop Mode' '" .. (on and "Floating Desktop ON (free overlap)" or "Tiling Mode ON") .. "'"))
end

hl.bind(mainMod .. " + CTRL + space", toggle_floating_workspace)

-- ── Layouts, Groups & Switchers ───────────────────────────────────────────────
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + M", hl.dsp.layout("splitratio 0.3"))
hl.bind(mainMod .. " + CTRL + D", hl.dsp.layout("removemaster"))
hl.bind(mainMod .. " + I", hl.dsp.layout("addmaster"))
hl.bind(mainMod .. " + K", hl.dsp.layout("cycleprev"))
hl.bind(mainMod .. " + CTRL + Return", hl.dsp.layout("swapwithmaster"))

hl.bind(mainMod .. " + G", hl.dsp.group.toggle())
hl.bind(mainMod .. " + CTRL + tab", hl.dsp.group.next())
hl.bind(mainMod .. " + CTRL + SHIFT + tab", hl.dsp.group.prev())
hl.bind("ALT + tab", hl.dsp.exec_cmd(UserScripts .. "/AltTab.sh f"))
hl.bind("ALT + SHIFT + tab", hl.dsp.exec_cmd(UserScripts .. "/AltTab.sh b"))

-- ── Hardware, Media & Screenshots ─────────────────────────────────────────────
hl.bind("xf86audioraisevolume", hl.dsp.exec_cmd(scriptsDir .. "/Volume.sh --inc"), { locked = true, repeating = true })
hl.bind("xf86audiolowervolume", hl.dsp.exec_cmd(scriptsDir .. "/Volume.sh --dec"), { locked = true, repeating = true })
hl.bind("xf86AudioMicMute", hl.dsp.exec_cmd(scriptsDir .. "/Volume.sh --toggle-mic"), { locked = true })
hl.bind("xf86audiomute", hl.dsp.exec_cmd(scriptsDir .. "/Volume.sh --toggle"), { locked = true })
hl.bind("xf86Sleep", hl.dsp.exec_cmd("systemctl suspend"), { locked = true })
hl.bind("xf86Rfkill", hl.dsp.exec_cmd(scriptsDir .. "/AirplaneMode.sh"), { locked = true })
hl.bind("xf86KbdBrightnessDown", hl.dsp.exec_cmd(scriptsDir .. "/BrightnessKbd.sh --dec"), { repeating = true })
hl.bind("xf86KbdBrightnessUp", hl.dsp.exec_cmd(scriptsDir .. "/BrightnessKbd.sh --inc"), { repeating = true })
hl.bind("xf86MonBrightnessDown", hl.dsp.exec_cmd(scriptsDir .. "/Brightness.sh --dec"), { repeating = true })
hl.bind("xf86MonBrightnessUp", hl.dsp.exec_cmd(scriptsDir .. "/Brightness.sh --inc"), { repeating = true })
hl.bind("xf86TouchpadToggle", hl.dsp.exec_cmd(scriptsDir .. "/TouchPad.sh"))
hl.bind("xf86Launch1", hl.dsp.exec_cmd("rog-control-center"))
hl.bind("xf86Launch3", hl.dsp.exec_cmd("asusctl led-mode -n"))
hl.bind("xf86Launch4", hl.dsp.exec_cmd("asusctl profile -n"))

hl.bind("XF86AudioPlay", hl.dsp.exec_cmd(scriptsDir .. "/MediaCtrl.sh --pause"), { locked = true })
hl.bind("xf86AudioPause", hl.dsp.exec_cmd(scriptsDir .. "/MediaCtrl.sh --pause"), { locked = true })
hl.bind("xf86AudioNext", hl.dsp.exec_cmd(scriptsDir .. "/MediaCtrl.sh --nxt"), { locked = true })
hl.bind("xf86AudioPrev", hl.dsp.exec_cmd(scriptsDir .. "/MediaCtrl.sh --prv"), { locked = true })
hl.bind("xf86audiostop", hl.dsp.exec_cmd(scriptsDir .. "/MediaCtrl.sh --stop"), { locked = true })

hl.bind(mainMod .. " + Print", hl.dsp.exec_cmd(scriptsDir .. "/ScreenShot.sh --now"))
hl.bind(mainMod .. " + SHIFT + Print", hl.dsp.exec_cmd(scriptsDir .. "/ScreenShot.sh --area"))
hl.bind(mainMod .. " + CTRL + Print", hl.dsp.exec_cmd(scriptsDir .. "/ScreenShot.sh --in5"))
hl.bind(mainMod .. " + CTRL + SHIFT + Print", hl.dsp.exec_cmd(scriptsDir .. "/ScreenShot.sh --in10"))
hl.bind("ALT + Print", hl.dsp.exec_cmd(scriptsDir .. "/ScreenShot.sh --active"))
hl.bind(mainMod .. " + F6", hl.dsp.exec_cmd(scriptsDir .. "/ScreenShot.sh --now"))
hl.bind(mainMod .. " + SHIFT + F6", hl.dsp.exec_cmd(scriptsDir .. "/ScreenShot.sh --area"))
hl.bind(mainMod .. " + CTRL + F6", hl.dsp.exec_cmd(scriptsDir .. "/ScreenShot.sh --in5"))
hl.bind(mainMod .. " + ALT + F6", hl.dsp.exec_cmd(scriptsDir .. "/ScreenShot.sh --in10"))
hl.bind("ALT + F6", hl.dsp.exec_cmd(scriptsDir .. "/ScreenShot.sh --active"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd(scriptsDir .. "/ScreenShot.sh --swappy"))

-- ── Focus, Resize, Move & Workspaces ──────────────────────────────────────────
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))

hl.bind(mainMod .. " + SHIFT + left", hl.dsp.window.resize({ x = -50, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.resize({ x = 50, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + SHIFT + up", hl.dsp.window.resize({ x = 0, y = -50, relative = true }), { repeating = true })
hl.bind(mainMod .. " + SHIFT + down", hl.dsp.window.resize({ x = 0, y = 50, relative = true }), { repeating = true })

hl.bind(mainMod .. " + CTRL + left", function()
    local w = hl.get_active_window()
    if w and w.floating then hl.dispatch(hl.dsp.window.move({ x = -40, y = 0, relative = true }))
    else hl.dispatch(hl.dsp.window.move({ direction = "l" })) end
end, { repeating = true })
hl.bind(mainMod .. " + CTRL + right", function()
    local w = hl.get_active_window()
    if w and w.floating then hl.dispatch(hl.dsp.window.move({ x = 40, y = 0, relative = true }))
    else hl.dispatch(hl.dsp.window.move({ direction = "r" })) end
end, { repeating = true })
hl.bind(mainMod .. " + CTRL + up", function()
    local w = hl.get_active_window()
    if w and w.floating then hl.dispatch(hl.dsp.window.move({ x = 0, y = -40, relative = true }))
    else hl.dispatch(hl.dsp.window.move({ direction = "u" })) end
end, { repeating = true })
hl.bind(mainMod .. " + CTRL + down", function()
    local w = hl.get_active_window()
    if w and w.floating then hl.dispatch(hl.dsp.window.move({ x = 0, y = 40, relative = true }))
    else hl.dispatch(hl.dsp.window.move({ direction = "d" })) end
end, { repeating = true })

hl.bind(mainMod .. " + tab", hl.dsp.focus({ workspace = "m+1" }))
hl.bind(mainMod .. " + SHIFT + tab", hl.dsp.focus({ workspace = "m-1" }))
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + period", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + comma", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + SHIFT + U", hl.dsp.window.move({ workspace = "special" }))
hl.bind(mainMod .. " + U", hl.dsp.workspace.toggle_special(""))

for i = 1, 10 do
    local code = "code:" .. (9 + i)
    hl.bind(mainMod .. " + " .. code, hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. code, hl.dsp.window.move({ workspace = i }))
    hl.bind(mainMod .. " + CTRL + " .. code, hl.dsp.window.move({ workspace = i, follow = false }))
end

hl.bind(mainMod .. " + SHIFT + bracketleft", hl.dsp.window.move({ workspace = -1 }))
hl.bind(mainMod .. " + SHIFT + bracketright", hl.dsp.window.move({ workspace = "+1" }))
hl.bind(mainMod .. " + CTRL + bracketleft", hl.dsp.window.move({ workspace = -1, follow = false }))
hl.bind(mainMod .. " + CTRL + bracketright", hl.dsp.window.move({ workspace = "+1", follow = false }))

hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag())
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize())

-- ── Environment Variables ─────────────────────────────────────────────────────
hl.env("CLUTTER_BACKEND", "wayland")
hl.env("GDK_BACKEND", "wayland,x11")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("QT_SCALE_FACTOR", "1")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_QUICK_CONTROLS_STYLE", "org.hyprland.style")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("GDK_SCALE", "1")
hl.env("HYPRCURSOR_THEME", "Bibata-Modern-Ice")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("LIBVA_DRIVER_NAME", "radeonsi")
hl.env("VDPAU_DRIVER", "radeonsi")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "mesa")
hl.env("WLR_DRM_NO_ATOMIC", "1")
hl.env("NO_ATOMIC", "1")
hl.env("_JAVA_AWT_WM_NONREPARENTING", "1")

-- ── Monitors & Workspaces ─────────────────────────────────────────────────────
hl.monitor({ output = "HDMI-A-1", mode = "2560x1440@120", position = "0x0", scale = "1" })
hl.monitor({ output = "desc:LG Electronics LG IPS QHD 605TFVB0Q359", mode = "2560x1440@59.95", position = "0x0", scale = "1" })
hl.monitor({ output = "desc:Acer Technologies VG240Y S 0x10321758", mode = "1920x1080@120", position = "0x0", scale = "1" })
hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto-right", scale = "1.2" })

hl.workspace_rule({ workspace = "1", monitor = "HDMI-A-1", default = true })
hl.workspace_rule({ workspace = "2", monitor = "HDMI-A-1" })
hl.workspace_rule({ workspace = "3", monitor = "HDMI-A-1" })
hl.workspace_rule({ workspace = "4", monitor = "HDMI-A-1" })
hl.workspace_rule({ workspace = "5", monitor = "HDMI-A-1" })
hl.workspace_rule({ workspace = "6", monitor = "HDMI-A-3" })

-- ── Touchpad & MacBook-style Gestures ─────────────────────────────────────────
hl.device({ name = "asue1209:00-04f3:319f-touchpad", enabled = true })

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 3, direction = "up", action = function()
    hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set" }))
end })
hl.gesture({ fingers = 3, direction = "down", action = function()
    hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "unset" }))
    hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "unset" }))
end })
hl.gesture({ fingers = 3, direction = "pinch", action = "float" })

-- ── Window Rules ──────────────────────────────────────────────────────────────
hl.window_rule({
    match = { class = "^(mpv|com\\.github\\.rafostar\\.Clapper)$" },
    opacity = "1.0 override 1.0 override 1.0 override",
    no_dim = true,
})

hl.window_rule({
    match = { class = "^(dev\\.dataraj\\.WallpaperStudio)$" },
    float = true,
    center = true,
    size = "1140 680",
    opacity = "0.96 0.92",
})

hl.layer_rule({
    name = "waybar-frosted",
    match = { namespace = "^waybar$" },
    blur = true,
    ignore_alpha = 0.15,
})

-- ── Theme, Curves & Smooth macOS-style Animations ─────────────────────────────
local color0 = "rgb(010100)"
local color15 = "rgb(F3E9D6)"

hl.curve("macEase",   { type = "bezier", points = { { 0.22, 1.0 },  { 0.36, 1.0 } } })
hl.curve("macSpring", { type = "bezier", points = { { 0.16, 1.0 },  { 0.30, 1.0 } } })
hl.curve("liner",     { type = "bezier", points = { { 1, 1 },       { 1, 1 } } })

hl.animation({ leaf = "windows",       enabled = true, speed = 4, bezier = "macSpring", style = "popin 88%" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4, bezier = "macSpring", style = "popin 88%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 3, bezier = "macEase",   style = "popin 88%" })
hl.animation({ leaf = "windowsMove",   enabled = true, speed = 4, bezier = "macEase" })
hl.animation({ leaf = "border",        enabled = true, speed = 2, bezier = "liner" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3, bezier = "macEase" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 4, bezier = "macEase",   style = "slide" })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 4, bezier = "macEase",   style = "slide" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 4, bezier = "macEase",   style = "slide" })

-- ── Core Hyprland Settings ────────────────────────────────────────────────────
hl.config({
    general = {
        border_size = 2,
        gaps_in = 0,
        gaps_out = 4,
        col = {
            active_border = "rgba(243, 233, 214, 0.55)",
            inactive_border = "rgba(30, 25, 20, 0.35)",
        },
        resize_on_border = true,
        extend_border_grab_area = 24,
        hover_icon_on_border = true,
        layout = "dwindle",
        snap = {
            enabled = true,
            window_gap = 10,
            monitor_gap = 10,
            border_overlap = false,
            respect_gaps = true,
        },
    },
    decoration = {
        rounding = 12,
        active_opacity = 1.0,
        inactive_opacity = 1.0,
        fullscreen_opacity = 1.0,
        dim_inactive = false,
        dim_strength = 0.05,
        dim_special = 0.75,
        blur = {
            enabled = true,
            size = 6,
            passes = 2,
            new_optimizations = true,
            xray = false,
        },
        shadow = {
            enabled = true,
            range = 20,
            render_power = 3,
            color = "rgba(0, 0, 0, 0.50)",
            color_inactive = "rgba(0, 0, 0, 0.25)",
        },
    },
    group = {
        col = { border_active = color15 },
        groupbar = { col = { active = color0 } },
    },
    animations = { enabled = true },
    dwindle = { preserve_split = true, special_scale_factor = 0.8 },
    master = { new_status = "master", new_on_top = 1, mfact = 0.5 },
    input = {
        kb_layout = "us",
        kb_variant = "",
        kb_model = "",
        kb_options = "",
        kb_rules = "",
        repeat_rate = 50,
        repeat_delay = 300,
        sensitivity = 0,
        numlock_by_default = true,
        left_handed = false,
        follow_mouse = true,
        float_switch_override_focus = 2,
        touchpad = {
            disable_while_typing = true,
            natural_scroll = true,
            scroll_factor = 0.55,
            clickfinger_behavior = true,
            middle_button_emulation = true,
            tap_to_click = true,
            tap_and_drag = true,
            drag_lock = 0,
        },
        touchdevice = { enabled = true },
        tablet = { transform = 0, left_handed = 0 },
    },
    gestures = {
        workspace_swipe_distance = 220,
        workspace_swipe_cancel_ratio = 0.25,
        workspace_swipe_min_speed_to_force = 15,
        workspace_swipe_forever = true,
        workspace_swipe_direction_lock = true,
        workspace_swipe_create_new = true,
    },
    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        vrr = 2,
        mouse_move_enables_dpms = true,
        enable_swallow = true,
        swallow_regex = "^(kitty)$",
        focus_on_activate = true,
        initial_workspace_tracking = 0,
        middle_click_paste = false,
        on_focus_under_fullscreen = 1,
        new_float_force_onscreen = 2,
        float_force_onscreen = 1,
    },
    binds = {
        workspace_back_and_forth = true,
        allow_workspace_cycles = true,
        pass_mouse_when_bound = false,
        movefocus_cycles_fullscreen = true,
        allow_pin_fullscreen = true,
    },
    xwayland = { enabled = true, force_zero_scaling = true },
    render = { direct_scanout = false, cm_auto_hdr = 1 },
    cursor = {
        sync_gsettings_theme = true,
        no_hardware_cursors = 2,
        enable_hyprcursor = true,
        warp_on_change_workspace = 2,
        no_warps = true,
    },
})

-- ── Startup Daemons ───────────────────────────────────────────────────────────
hl.on("hyprland.start", function()
    hl.exec_cmd("swww-daemon --format xrgb")
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE PATH")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE PATH")
    hl.exec_cmd("tmux set-environment -g WAYLAND_DISPLAY \"$WAYLAND_DISPLAY\" 2>/dev/null || true")
    hl.exec_cmd("sh -c '[ -n \"$WAYLAND_DISPLAY\" ] && [ ! -e \"$XDG_RUNTIME_DIR/wayland-0\" ] && ln -sf \"$WAYLAND_DISPLAY\" \"$XDG_RUNTIME_DIR/wayland-0\"'")
    hl.exec_cmd("waybar &")
    hl.exec_cmd("nm-applet --indicator &")
    hl.exec_cmd("swaync &")
    hl.exec_cmd("blueman-applet &")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("hypridle &")
    hl.exec_cmd(HOME .. "/.config/hypr/scripts/display_init.sh")
    hl.exec_cmd(HOME .. "/.config/hypr/scripts/launch-eww.sh --sync &")
end)

-- Auto-sync Eww widgets across all monitors when external display is plugged in
hl.on("monitor.added", function()
    hl.exec_cmd(HOME .. "/.config/hypr/scripts/launch-eww.sh --sync &")
end)

-- Auto-raise clicked/focused floating windows above overlapping siblings
hl.on("window.active", function(win)
    if win and win.floating then
        hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = win }))
    end
end)

-- Auto-float newly opened apps when workspace is in Floating Desktop Mode
hl.on("window.open", function(win)
    if not win then return end
    local ws = win.workspace
    if ws and floating_workspaces[ws.id] and not win.floating then
        hl.dispatch(hl.dsp.window.float({ action = "toggle", window = win }))
        hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = win }))
    end
end)
