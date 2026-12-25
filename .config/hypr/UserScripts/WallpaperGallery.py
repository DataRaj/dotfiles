#!/usr/bin/env python3
"""Desktop & Wallpaper Studio (GTK4 + Libadwaita): Wallpaper Gallery + Eww Widget Control."""
import argparse
import hashlib
import json
import os
import random
import re
import subprocess
import sys
import threading

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, Gdk, GdkPixbuf, Gio, GLib, Gtk

WALL_DIR = os.path.expanduser("~/Pictures/wallpapers")
THUMB_DIR = os.path.expanduser("~/.cache/wall_thumbs")
APPLY_SCRIPT = os.path.expanduser("~/.config/hypr/UserScripts/WallpaperSelect.sh")
WIDGET_CTL = os.path.expanduser("~/.config/eww/scripts/widget_ctl.py")
WALLUST_SCSS = os.path.expanduser("~/.config/eww/wallust-colors.scss")
CURRENT_LINK = os.path.expanduser("~/.config/rofi/.current_wallpaper")
EXTS = {".jpg", ".jpeg", ".png", ".webp", ".gif"}
TRANSITIONS = ["wave", "grow", "wipe", "outer", "fade", "random"]
THEMES = ["paper", "obsidian", "glass", "wallust"]


def read_wallust_accent() -> str:
    if os.path.exists(WALLUST_SCSS):
        try:
            text = open(WALLUST_SCSS, "r", encoding="utf-8").read()
            m = re.search(r"\$wall_accent:\s*(#[0-9A-Fa-f]{6})", text)
            if m:
                return m.group(1)
        except Exception:
            pass
    return "#d97762"


def thumb_path_for(src: str) -> str:
    if src.lower().endswith(".gif"):
        return src
    h = hashlib.sha1(src.encode("utf-8")).hexdigest()
    thumb = os.path.join(THUMB_DIR, f"{h}.jpg")
    if not os.path.exists(thumb) or os.path.getmtime(thumb) < os.path.getmtime(src):
        os.makedirs(THUMB_DIR, exist_ok=True)
        subprocess.run(
            [
                "magick",
                f"{src}[0]",
                "-thumbnail",
                "360x202^",
                "-gravity",
                "center",
                "-extent",
                "360x202",
                "-quality",
                "88",
                thumb,
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=10,
        )
    return thumb if os.path.exists(thumb) else src


def scan_wallpapers():
    items = []
    if not os.path.isdir(WALL_DIR):
        return items
    for root, _, names in os.walk(WALL_DIR):
        rel_dir = os.path.relpath(root, WALL_DIR)
        folder = "Root" if rel_dir == "." else os.path.basename(root)
        for name in names:
            if os.path.splitext(name)[1].lower() in EXTS:
                full = os.path.join(root, name)
                items.append(
                    {
                        "path": full,
                        "name": os.path.splitext(name)[0],
                        "filename": name,
                        "folder": folder,
                    }
                )
    items.sort(key=lambda x: x["name"].lower())
    return items


def get_widget_status():
    try:
        out = subprocess.check_output(["/usr/bin/python3", WIDGET_CTL, "status"], text=True, timeout=3)
        return json.loads(out)
    except Exception:
        return {
            "state": {
                "show_clock": True,
                "show_quote": True,
                "show_todo": True,
                "show_music": True,
                "show_memo": True,
                "show_sysmon": True,
                "opacity": 0.65,
                "theme": "paper",
            },
            "monitors": ["eDP-1", "HDMI-A-1"],
            "active": [],
        }


class WallpaperGalleryApp(Adw.Application):
    def __init__(self, initial_tab="wallpapers"):
        super().__init__(
            application_id="dev.dataraj.WallpaperStudio",
            flags=Gio.ApplicationFlags.NON_UNIQUE,
        )
        self.initial_tab = initial_tab
        self.items = scan_wallpapers()
        self.active_folder = "All"
        self.search_query = ""
        self.selected_item = None
        self.current_wall = os.path.realpath(CURRENT_LINK) if os.path.exists(CURRENT_LINK) else ""
        self.flow = None
        self.cards = []
        self.folder_buttons = {}
        self.preview_pic = None
        self.info_title = None
        self.info_meta = None
        self.trans_dropdown = None
        self.keep_open_switch = None
        self.search_entry = None
        self.stack = None
        self._opacity_timer = None

    def do_activate(self):
        Adw.StyleManager.get_default().set_color_scheme(Adw.ColorScheme.FORCE_DARK)
        self._apply_css(read_wallust_accent())

        win = Adw.ApplicationWindow(application=self)
        win.set_title("Desktop & Wallpaper Studio")
        win.set_default_size(1140, 680)
        win.set_size_request(900, 560)
        win.add_css_class("studio-window")

        key_ctrl = Gtk.EventControllerKey()
        key_ctrl.connect("key-pressed", self._on_key_pressed, win)
        win.add_controller(key_ctrl)

        root_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        win.set_content(root_box)

        # Header Bar with ViewSwitcher between Wallpapers & Widgets
        header = Adw.HeaderBar()
        header.add_css_class("studio-header")

        self.stack = Adw.ViewStack()
        switcher = Adw.ViewSwitcher()
        switcher.set_stack(self.stack)
        switcher.set_policy(Adw.ViewSwitcherPolicy.WIDE)
        header.set_title_widget(switcher)

        rand_btn = Gtk.Button(label="🎲 Random")
        rand_btn.add_css_class("pill")
        rand_btn.connect("clicked", lambda *_: self._apply_random(win))
        header.pack_end(rand_btn)

        count_lbl = Gtk.Label(label=f"{len(self.items)} wallpapers")
        count_lbl.add_css_class("dim-label")
        count_lbl.set_margin_start(8)
        header.pack_start(count_lbl)

        root_box.append(header)
        root_box.append(self.stack)

        # Tab 1: Wallpapers
        wall_page = self._build_wallpapers_page(win)
        p1 = self.stack.add_titled_with_icon(wall_page, "wallpapers", "Wallpapers", "preferences-desktop-wallpaper-symbolic")

        # Tab 2: Widgets Settings
        widgets_page = self._build_widgets_page()
        p2 = self.stack.add_titled_with_icon(widgets_page, "widgets", "Widgets", "preferences-desktop-display-symbolic")

        if self.initial_tab == "widgets":
            self.stack.set_visible_child(widgets_page)

        win.present()
        self._populate_cards_async()

    def _build_wallpapers_page(self, win):
        page = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)

        # Search + Folder Filter Strip
        top_controls = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
        top_controls.set_margin_start(14)
        top_controls.set_margin_end(14)
        top_controls.set_margin_top(8)
        top_controls.set_margin_bottom(6)

        search = Gtk.SearchEntry()
        search.set_placeholder_text("Search wallpapers... (Ctrl+F)")
        search.set_size_request(260, -1)
        search.connect("search-changed", self._on_search_changed)
        self.search_entry = search
        top_controls.append(search)

        folders = ["All"] + sorted({i["folder"] for i in self.items})
        filter_scroll = Gtk.ScrolledWindow()
        filter_scroll.set_policy(Gtk.PolicyType.AUTOMATIC, Gtk.PolicyType.NEVER)
        filter_scroll.set_hexpand(True)

        filter_box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        for folder in folders:
            btn = Gtk.ToggleButton(label=folder)
            btn.add_css_class("filter-pill")
            btn.set_active(folder == "All")
            btn.connect("toggled", self._on_folder_toggled, folder)
            self.folder_buttons[folder] = btn
            filter_box.append(btn)
        filter_scroll.set_child(filter_box)
        top_controls.append(filter_scroll)
        page.append(top_controls)

        # Main Split: Grid (Left) + Live Inspector (Right)
        paned = Gtk.Paned(orientation=Gtk.Orientation.HORIZONTAL)
        paned.set_vexpand(True)
        paned.set_position(760)
        paned.set_resize_start_child(True)
        paned.set_shrink_start_child(False)
        paned.set_resize_end_child(False)
        paned.set_shrink_end_child(False)

        grid_scroll = Gtk.ScrolledWindow()
        grid_scroll.set_vexpand(True)
        grid_scroll.set_hexpand(True)
        grid_scroll.set_margin_start(12)
        grid_scroll.set_margin_end(8)
        grid_scroll.set_margin_bottom(12)

        self.flow = Gtk.FlowBox()
        self.flow.set_valign(Gtk.Align.START)
        self.flow.set_max_children_per_line(4)
        self.flow.set_min_children_per_line(2)
        self.flow.set_selection_mode(Gtk.SelectionMode.SINGLE)
        self.flow.set_row_spacing(12)
        self.flow.set_column_spacing(12)
        self.flow.set_activate_on_single_click(False)
        self.flow.connect("selected-children-changed", self._on_selection_changed)
        self.flow.connect("child-activated", lambda *_: self._apply_selected(win))
        grid_scroll.set_child(self.flow)
        paned.set_start_child(grid_scroll)

        inspector = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        inspector.add_css_class("inspector-panel")
        inspector.set_size_request(330, -1)
        inspector.set_margin_start(8)
        inspector.set_margin_end(14)
        inspector.set_margin_bottom(14)

        preview_frame = Gtk.Frame()
        preview_frame.add_css_class("preview-frame")
        self.preview_pic = Gtk.Picture()
        self.preview_pic.set_content_fit(Gtk.ContentFit.COVER)
        self.preview_pic.set_size_request(310, 195)
        preview_frame.set_child(self.preview_pic)
        inspector.append(preview_frame)

        self.info_title = Gtk.Label(label="Select a wallpaper")
        self.info_title.add_css_class("title-3")
        self.info_title.set_wrap(True)
        self.info_title.set_xalign(0)
        inspector.append(self.info_title)

        self.info_meta = Gtk.Label(label="")
        self.info_meta.add_css_class("dim-label")
        self.info_meta.set_wrap(True)
        self.info_meta.set_xalign(0)
        inspector.append(self.info_meta)

        trans_row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        trans_lbl = Gtk.Label(label="120 FPS Transition")
        trans_lbl.set_hexpand(True)
        trans_lbl.set_xalign(0)
        self.trans_dropdown = Gtk.DropDown.new_from_strings(TRANSITIONS)
        self.trans_dropdown.set_selected(0)
        trans_row.append(trans_lbl)
        trans_row.append(self.trans_dropdown)
        inspector.append(trans_row)

        keep_row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        keep_lbl = Gtk.Label(label="Keep studio open after apply")
        keep_lbl.set_hexpand(True)
        keep_lbl.set_xalign(0)
        self.keep_open_switch = Gtk.Switch()
        self.keep_open_switch.set_active(False)
        keep_row.append(keep_lbl)
        keep_row.append(self.keep_open_switch)
        inspector.append(keep_row)

        spacer = Gtk.Box()
        spacer.set_vexpand(True)
        inspector.append(spacer)

        apply_btn = Gtk.Button(label="Apply Wallpaper (Enter)")
        apply_btn.add_css_class("suggested-action")
        apply_btn.add_css_class("apply-btn")
        apply_btn.connect("clicked", lambda *_: self._apply_selected(win))
        inspector.append(apply_btn)

        paned.set_end_child(inspector)
        page.append(paned)
        return page

    def _build_widgets_page(self):
        status = get_widget_status()
        st = status["state"]
        monitors = status["monitors"]
        active = set(status["active"])

        scroll = Gtk.ScrolledWindow()
        scroll.set_vexpand(True)
        clamp = Adw.Clamp()
        clamp.set_maximum_size(760)
        clamp.set_margin_top(18)
        clamp.set_margin_bottom(24)
        clamp.set_margin_start(16)
        clamp.set_margin_end(16)

        col = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=18)

        # Group 1: Monitors & Sync
        mon_group = Adw.PreferencesGroup(title="Connected Monitors", description="Show or hide desktop widgets per display")
        for mon in monitors:
            suffix = "edp" if mon == "eDP-1" else ("hdmi" if mon == "HDMI-A-1" else None)
            if not suffix:
                continue
            row = Adw.SwitchRow(title=mon, subtitle="Right-side cards + bottom-left SysMon")
            row.set_active(f"desktop_widgets_{suffix}" in active)
            row.connect("notify::active", self._on_monitor_toggle, mon)
            mon_group.add(row)

        sync_row = Adw.ActionRow(title="Resync All Monitors", subtitle="Re-open missing widgets + reload Eww config")
        sync_btn = Gtk.Button(label="Sync Now")
        sync_btn.add_css_class("pill")
        sync_btn.set_valign(Gtk.Align.CENTER)
        sync_row.add_suffix(sync_btn)
        sync_btn.connect("clicked", lambda *_: subprocess.Popen(["/usr/bin/python3", WIDGET_CTL, "sync"]))
        mon_group.add(sync_row)
        col.append(mon_group)

        # Group 2: Individual Widget Cards
        cards_group = Adw.PreferencesGroup(title="Widget Cards", description="Toggle individual Eww cards on/off live")
        card_defs = [
            ("show_clock", "Clock + Date Card", "Time, date, and quick calendar popup"),
            ("show_quote", "Quote Card", "Daily quote with Next / Edit actions"),
            ("show_todo", "Todo List Card", "Interactive tasks with Add / Clear"),
            ("show_music", "Music Player Card", "MPRIS cover art, progress bar, and controls"),
            ("show_memo", "Polaroid / Quick-Launch Card", "Files, Studio, Settings, and Theme buttons"),
            ("show_sysmon", "Sys + Mem (Mini-Btop)", "Bottom-left CPU, RAM, temp, and top 3 memory apps"),
        ]
        for key, title, sub in card_defs:
            row = Adw.SwitchRow(title=title, subtitle=sub)
            row.set_active(bool(st.get(key, True)))
            row.connect("notify::active", self._on_card_toggle, key)
            cards_group.add(row)
        col.append(cards_group)

        # Group 3: Theme & Opacity
        style_group = Adw.PreferencesGroup(title="Theme + Transparency")
        theme_row = Adw.ComboRow(title="Widget Theme", subtitle="Applies across all Eww cards immediately")
        theme_row.set_model(Gtk.StringList.new(THEMES))
        cur_theme = st.get("theme", "paper")
        if cur_theme in THEMES:
            theme_row.set_selected(THEMES.index(cur_theme))
        theme_row.connect("notify::selected", self._on_theme_changed)
        style_group.add(theme_row)

        op_row = Adw.ActionRow(title="Card Opacity", subtitle="Adjust widget transparency (25% – 100%)")
        scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 25, 100, 5)
        scale.set_value(round(float(st.get("opacity", 0.65)) * 100))
        scale.set_size_request(240, -1)
        scale.set_draw_value(True)
        scale.set_value_pos(Gtk.PositionType.RIGHT)
        scale.connect("value-changed", self._on_opacity_changed)
        op_row.add_suffix(scale)
        style_group.add(op_row)
        col.append(style_group)

        clamp.set_child(col)
        scroll.set_child(clamp)
        return scroll

    def _on_monitor_toggle(self, row, _pspec, mon):
        subprocess.Popen(["/usr/bin/python3", WIDGET_CTL, "set-monitor", mon, str(row.get_active()).lower()])

    def _on_card_toggle(self, row, _pspec, key):
        subprocess.Popen(["/usr/bin/python3", WIDGET_CTL, "set-card", key, str(row.get_active()).lower()])

    def _on_theme_changed(self, row, _pspec):
        idx = row.get_selected()
        if 0 <= idx < len(THEMES):
            subprocess.Popen(["/usr/bin/python3", WIDGET_CTL, "set-theme", THEMES[idx]])

    def _on_opacity_changed(self, scale):
        val = scale.get_value() / 100.0
        if self._opacity_timer:
            GLib.source_remove(self._opacity_timer)
        self._opacity_timer = GLib.timeout_add(140, self._apply_opacity_debounced, val)

    def _apply_opacity_debounced(self, val):
        self._opacity_timer = None
        subprocess.Popen(["/usr/bin/python3", WIDGET_CTL, "set-opacity", f"{val:.2f}"])
        return False

    def _apply_css(self, accent: str):
        css = f"""
        .studio-window {{
            background-color: rgba(16, 17, 23, 0.94);
            color: #eef1f7;
        }}
        .studio-header {{
            background-color: rgba(255, 255, 255, 0.03);
        }}
        .filter-pill {{
            border-radius: 999px;
            padding: 4px 14px;
            font-size: 12px;
            background: rgba(255, 255, 255, 0.06);
        }}
        .filter-pill:checked {{
            background: {accent};
            color: #ffffff;
            font-weight: bold;
        }}
        .wall-tile {{
            background: rgba(255, 255, 255, 0.05);
            border-radius: 14px;
            padding: 6px;
            border: 2px solid transparent;
        }}
        flowboxchild:selected .wall-tile {{
            border-color: {accent};
            background: rgba(255, 255, 255, 0.12);
        }}
        .wall-tile-active {{
            border-color: alpha({accent}, 0.65);
        }}
        .wall-pic {{
            border-radius: 10px;
        }}
        .wall-caption {{
            font-size: 12px;
            font-weight: 600;
            margin-top: 4px;
        }}
        .inspector-panel {{
            background: rgba(255, 255, 255, 0.04);
            border-radius: 16px;
            padding: 14px;
        }}
        .preview-frame {{
            border-radius: 12px;
            border: 1px solid rgba(255, 255, 255, 0.14);
        }}
        .apply-btn {{
            background: {accent};
            color: #ffffff;
            border-radius: 12px;
            padding: 10px;
            font-weight: bold;
        }}
        """
        provider = Gtk.CssProvider()
        provider.load_from_data(css.encode("utf-8"))
        Gtk.StyleContext.add_provider_for_display(
            Gdk.Display.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
        )

    def _populate_cards_async(self):
        idx = {"i": 0}
        first_selected = {"child": None}

        def add_batch():
            start = idx["i"]
            end = min(start + 12, len(self.items))
            for k in range(start, end):
                item = self.items[k]
                child = self._build_card(item)
                self.flow.append(child)
                self.cards.append((child, item))
                if os.path.realpath(item["path"]) == self.current_wall:
                    first_selected["child"] = child
                elif first_selected["child"] is None and k == 0:
                    first_selected["child"] = child
            idx["i"] = end
            if end < len(self.items):
                return True
            if first_selected["child"] is not None:
                self.flow.select_child(first_selected["child"])
            return False

        GLib.idle_add(add_batch)

    def _build_card(self, item):
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
        box.add_css_class("wall-tile")
        if os.path.realpath(item["path"]) == self.current_wall:
            box.add_css_class("wall-tile-active")

        pic = Gtk.Picture()
        pic.add_css_class("wall-pic")
        pic.set_size_request(196, 110)
        pic.set_content_fit(Gtk.ContentFit.COVER)
        pic.set_filename(thumb_path_for(item["path"]))

        lbl = Gtk.Label(label=item["name"])
        lbl.add_css_class("wall-caption")
        lbl.set_ellipsize(3)
        lbl.set_max_width_chars(20)

        box.append(pic)
        box.append(lbl)

        child = Gtk.FlowBoxChild()
        child.set_child(box)
        child._item = item
        return child

    def _refresh_filter(self):
        q = self.search_query
        folder = self.active_folder
        for child, item in self.cards:
            match_folder = folder == "All" or item["folder"] == folder
            match_text = not q or q in item["name"].lower() or q in item["folder"].lower()
            child.set_visible(match_folder and match_text)

    def _on_search_changed(self, entry):
        self.search_query = entry.get_text().strip().lower()
        self._refresh_filter()

    def _on_folder_toggled(self, btn, folder):
        if not btn.get_active():
            if self.active_folder == folder:
                btn.set_active(True)
            return
        self.active_folder = folder
        for f, b in self.folder_buttons.items():
            if f != folder and b.get_active():
                b.set_active(False)
        self._refresh_filter()

    def _on_selection_changed(self, flow):
        sel = flow.get_selected_children()
        if not sel:
            return
        item = sel[0]._item
        self.selected_item = item
        self.info_title.set_text(item["name"])
        path = item["path"]
        size_mb = os.path.getsize(path) / (1024 * 1024)
        self.info_meta.set_text(f"Folder: {item['folder']} · {size_mb:.1f} MB\nLoading dimensions...")
        self.preview_pic.set_filename(thumb_path_for(path))

        def load_full():
            try:
                _fmt, w, h = GdkPixbuf.Pixbuf.get_file_info(path)
                meta = f"Folder: {item['folder']} · {w}×{h} · {size_mb:.1f} MB"
            except Exception:
                meta = f"Folder: {item['folder']} · {size_mb:.1f} MB"
            GLib.idle_add(self._update_preview_if_current, path, meta)

        threading.Thread(target=load_full, daemon=True).start()

    def _update_preview_if_current(self, path, meta):
        if self.selected_item and self.selected_item["path"] == path:
            self.info_meta.set_text(meta)
            self.preview_pic.set_filename(path)
        return False

    def _selected_transition(self) -> str:
        item = self.trans_dropdown.get_selected_item()
        return item.get_string() if item else "wave"

    def _apply_path(self, path: str, win):
        trans = self._selected_transition()
        subprocess.Popen(
            [APPLY_SCRIPT, "--apply", path, trans],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        if not self.keep_open_switch.get_active():
            win.close()

    def _apply_selected(self, win):
        if self.selected_item:
            self._apply_path(self.selected_item["path"], win)

    def _apply_random(self, win):
        visible = [it for ch, it in self.cards if ch.get_visible()]
        pool = visible if visible else self.items
        if pool:
            self._apply_path(random.choice(pool)["path"], win)

    def _on_key_pressed(self, _ctrl, keyval, _keycode, state, win):
        if keyval == Gdk.KEY_Escape:
            win.close()
            return True
        if (state & Gdk.ModifierType.CONTROL_MASK) and keyval == Gdk.KEY_f:
            if self.stack:
                self.stack.set_visible_child_name("wallpapers")
            if self.search_entry:
                self.search_entry.grab_focus()
            return True
        return False


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--tab", default="wallpapers", choices=["wallpapers", "widgets"])
    args, remaining = parser.parse_known_args()
    app = WallpaperGalleryApp(initial_tab=args.tab)
    app.run([sys.argv[0], *remaining])
