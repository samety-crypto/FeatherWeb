#!/bin/bash

python3 - << 'PY'
import os
import base64
try:
    from urllib.parse import quote_plus
except ImportError:
    from urllib import quote_plus

import gi
gi.require_version('Gtk', '3.0')

USE_WK2 = True
try:
    try:
        gi.require_version('WebKit2', '4.1')
    except ValueError:
        gi.require_version('WebKit2', '4.0')
    from gi.repository import WebKit2 as WebKitMod
except ValueError:
    gi.require_version('WebKit', '3.0')
    from gi.repository import WebKit as WebKitMod
    USE_WK2 = False

from gi.repository import Gtk, Gdk, Pango, GLib


class FeatherWeb(Gtk.Window):
    def __init__(self):
        super().__init__(title="FeatherWeb")
        self.set_default_size(1200, 800)
        self.connect("destroy", Gtk.main_quit)

        ic = "/usr/share/icons/Mint-Y/apps/256/web-browser.png"
        if os.path.exists(ic):
            try:
                self.set_icon_from_file(ic)
            except Exception:
                pass

                # Récupération des couleurs réelles du thème GTK (clair ou sombre)
        ctx = self.get_style_context()
        ok_bg, c_bg = ctx.lookup_color("theme_base_color")
        if not ok_bg:
            ok_bg, c_bg = ctx.lookup_color("theme_bg_color")
        ok_fg, c_fg = ctx.lookup_color("theme_fg_color")

        bg_hex = "#{:02x}{:02x}{:02x}".format(int(c_bg.red*255), int(c_bg.green*255), int(c_bg.blue*255)) if ok_bg else "#ffffff"
        fg_hex = "#{:02x}{:02x}{:02x}".format(int(c_fg.red*255), int(c_fg.green*255), int(c_fg.blue*255)) if ok_fg else "#000000"

        css_theme = (
            "html, body {{ background-color: {bg}; color: {fg}; font-family: sans-serif; }}\n"
            "input, button, select, textarea {{ background-color: {bg}; color: {fg}; border: 1px solid {fg}; }}\n"
        ).format(bg=bg_hex, fg=fg_hex)

        self.css_os_uri = "data:text/css;base64," + base64.b64encode(css_theme.encode("utf-8")).decode("ascii")
        self.html_vide = "<!DOCTYPE html><html><head><style>body{{background:{bg};margin:0;}}</style></head><body></body></html>".format(bg=bg_hex)


        vbox = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        self.add(vbox)

        # 1. Onglets + bouton "+" agrandi style Firefox
        self.nb = Gtk.Notebook()
        self.nb.set_scrollable(True)
        self.nb.set_show_border(False)
        vbox.pack_start(self.nb, False, False, 0)

        self.plus_box = Gtk.Box()
        lbl_p = Gtk.Label()
        lbl_p.set_markup("<span size='x-large' weight='bold'>+</span>")
        lbl_p.set_margin_start(10)
        lbl_p.set_margin_end(10)
        self.nb.append_page(self.plus_box, lbl_p)

        # 2. Barre de navigation + URL + Zoom à droite
        barre = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=6)
        barre.set_margin_top(4)
        barre.set_margin_bottom(4)
        barre.set_margin_start(6)
        barre.set_margin_end(6)
        vbox.pack_start(barre, False, False, 0)

        b_ret = Gtk.Button(label="◀")
        b_sui = Gtk.Button(label="▶")
        b_rel = Gtk.Button(label="↻")
        b_ret.connect("clicked", lambda w: self.wv().go_back())
        b_sui.connect("clicked", lambda w: self.wv().go_forward())
        b_rel.connect("clicked", lambda w: self.wv().reload())

        self.url_bar = Gtk.Entry()
        self.url_bar.set_placeholder_text("Adresse, recherche, ou glisser-déposer un fichier...")
        self.url_bar.connect("activate", self.on_enter)

        # Gestionnaire de zoom (placé à droite)
        z_box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=0)
        z_box.get_style_context().add_class("linked")
        b_zm = Gtk.Button(label="−")
        self.b_zr = Gtk.Button(label="100%")
        b_zp = Gtk.Button(label="+")
        b_zm.connect("clicked", lambda w: self.zoom(-0.1))
        self.b_zr.connect("clicked", lambda w: self.zoom(0, True))
        b_zp.connect("clicked", lambda w: self.zoom(0.1))
        for b in (b_zm, self.b_zr, b_zp):
            z_box.pack_start(b, False, False, 0)

        # Glisser-déposer sécurisé sur la barre d'outils (sans conflit avec WebKit)
        barre.drag_dest_set(Gtk.DestDefaults.ALL, [], Gdk.DragAction.COPY)
        barre.drag_dest_add_uri_targets()
        barre.connect("drag-data-received", self.on_drop)


        for w in (b_ret, b_sui, b_rel):
            barre.pack_start(w, False, False, 0)
        barre.pack_start(self.url_bar, True, True, 0)
        barre.pack_start(z_box, False, False, 0)

        # 3. Zone des pages
        self.stack = Gtk.Stack()
        vbox.pack_start(self.stack, True, True, 0)

        self.nouvel_onglet()
        self.nb.connect("switch-page", self.on_switch)
        self.show_all()

    def wv(self):
        p = self.nb.get_nth_page(self.nb.get_current_page())
        return getattr(p, "wv", None)

    def nouvel_onglet(self, url="about:blank"):
        wv = WebKitMod.WebView()
        settings = wv.get_settings()
        if hasattr(settings, "set_property"):
            try:
                settings.set_property("user-stylesheet-uri", self.css_os_uri)
            except Exception:
                pass

        wv.connect("notify::title", self.maj_titre)
        wv.connect("notify::uri", self.maj_uri)

        # Conteneur défilant (indispensable pour scroller avec WebKit 3.0)
        scroll = Gtk.ScrolledWindow()
        scroll.set_policy(Gtk.PolicyType.AUTOMATIC, Gtk.PolicyType.AUTOMATIC)
        scroll.add(wv)
        scroll.show_all()

        hdr = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=4)
        lbl = Gtk.Label(label="Nouvel onglet")
        lbl.set_width_chars(16)
        lbl.set_max_width_chars(20)
        lbl.set_ellipsize(Pango.EllipsizeMode.END)
        lbl.set_xalign(0.0)
        btn_x = Gtk.Button(label="×")
        btn_x.set_relief(Gtk.ReliefStyle.NONE)
        btn_x.connect("clicked", self.fermer_onglet, scroll)
        hdr.pack_start(lbl, True, True, 0)
        hdr.pack_start(btn_x, False, False, 0)
        hdr.show_all()

        dummy = Gtk.Box()
        dummy.wv = wv
        dummy.scroll = scroll
        dummy.lbl = lbl
        pos = self.nb.get_n_pages() - 1
        self.nb.insert_page(dummy, hdr, pos)
        self.nb.show_all()
        self.stack.add(scroll)
        self.nb.set_current_page(pos)
        self.stack.set_visible_child(scroll)

        if url == "about:blank":
            wv.load_string(self.html_vide, "text/html", "UTF-8", "about:blank")
            self.url_bar.set_text("")
            self.url_bar.grab_focus()
        else:
            wv.load_uri(url)

    def fermer_onglet(self, btn, scroll):
        if self.nb.get_n_pages() <= 2:
            p0 = self.nb.get_nth_page(0)
            p0.wv.load_string(self.html_vide, "text/html", "UTF-8", "about:blank")
            self.url_bar.set_text("")
            p0.lbl.set_text("Nouvel onglet")
            return
        for i in range(self.nb.get_n_pages() - 1):
            p = self.nb.get_nth_page(i)
            if getattr(p, "scroll", None) == scroll:
                if self.nb.get_current_page() == i:
                    self.nb.set_current_page(max(0, i - 1))
                self.nb.remove_page(i)
                self.stack.remove(scroll)
                scroll.destroy()
                break

    def on_switch(self, nb, page, num):
        if page == self.plus_box:
            GLib.idle_add(self.nouvel_onglet)
            return
        scroll = getattr(page, "scroll", None)
        wv = getattr(page, "wv", None)
        if scroll and wv:
            self.stack.set_visible_child(scroll)
            uri = wv.get_uri() or ""
            self.url_bar.set_text("" if uri == "about:blank" else uri)
            self.b_zr.set_label("{}%".format(int(round(wv.get_zoom_level() * 100))))

    def on_enter(self, entry):
        t = entry.get_text().strip()
        if not t:
            return
        if t.startswith(("http://", "https://", "file://", "about:")):
            url = t
        elif os.path.exists(t):
            url = "file://" + os.path.abspath(t)
        elif "." in t and " " not in t:
            url = "https://" + t
        else:
            url = "http://frogfind.com/?q=" + quote_plus(t)
        self.wv().load_uri(url)

    def on_drop(self, w, ctx, x, y, data, info, time):
        uris = data.get_uris()
        if uris:
            self.wv().load_uri(uris)
            for u in uris[1:]:
                self.nouvel_onglet(u)

    def zoom(self, d, reset=False):
        wv = self.wv()
        z = 1.0 if reset else round(max(0.3, min(3.0, wv.get_zoom_level() + d)), 2)
        wv.set_zoom_level(z)
        self.b_zr.set_label("{}%".format(int(round(z * 100))))

    def maj_titre(self, wv, p):
        t = wv.get_title() or "Nouvel onglet"
        for i in range(self.nb.get_n_pages() - 1):
            pg = self.nb.get_nth_page(i)
            if getattr(pg, "wv", None) == wv:
                pg.lbl.set_text(t)

    def maj_uri(self, wv, p):
        if wv == self.wv():
            u = wv.get_uri() or ""
            self.url_bar.set_text("" if u == "about:blank" else u)


FeatherWeb()
Gtk.main()
PY
