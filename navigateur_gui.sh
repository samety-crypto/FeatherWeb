#!/bin/bash
python3 - << 'PY'
import os, sys, base64
try:
    from urllib.parse import unquote, quote_plus
except ImportError:
    from urllib import unquote, quote_plus
import gi
gi.require_version("Gtk", "3.0")
gi.require_version("WebKit", "3.0")
from gi.repository import Gtk, WebKit, Pango, GLib

class WebBrowser(Gtk.Window):
    def __init__(self):
        Gtk.Window.__init__(self, title="Web Browser")
        self.set_default_size(1200, 800)
        self.connect("destroy", Gtk.main_quit)
        ic = "/usr/share/icons/Mint-Y/apps/256/web-browser.png"
        if os.path.exists(ic):
            try: self.set_icon_from_file(ic)
            except Exception: pass
        self.url_accueil = "http://frogfind.com"
        self.css_os_uri = ""
        self.en_cours = False

        vbox = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        self.add(vbox)

        # 1. Vrais onglets GTK natifs en haut
        self.tab_notebook = Gtk.Notebook()
        self.tab_notebook.set_scrollable(True)
        self.tab_notebook.set_show_border(False)

        # Onglet special "+" place juste apres les onglets
        self.plus_dummy = Gtk.Box()
        lbl_plus = Gtk.Label(label=" + ")
        self.tab_notebook.append_page(self.plus_dummy, lbl_plus)

        # 2. Barre d adresse juste en dessous des vrais onglets
        barre = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=4)
        barre.set_margin_top(4); barre.set_margin_bottom(4)
        barre.set_margin_start(6); barre.set_margin_end(6)
        b_ret = Gtk.Button(label="◀")
        b_sui = Gtk.Button(label="▶")
        self.btn_reload = Gtk.Button(label="↻")
        b_fic = Gtk.Button(label="📂 Fichier")
        self.url_bar = Gtk.Entry()
        self.url_bar.set_placeholder_text("Rechercher sur FrogFind, URL ou fichier...")
        for w in (b_ret, b_sui, self.btn_reload, b_fic): barre.pack_start(w, False, False, 0)
        barre.pack_start(self.url_bar, True, True, 0)

        # 3. Zone des pages web en dessous
        self.notebook = Gtk.Notebook()
        self.notebook.set_show_tabs(False)
        self.notebook.set_show_border(False)

        vbox.pack_start(self.tab_notebook, False, False, 0)
        vbox.pack_start(barre, False, False, 0)
        vbox.pack_start(self.notebook, True, True, 0)

        self.css_os_uri = self.generer_css_systeme()
        b_ret.connect("clicked", lambda w: self.webview_actuelle().go_back())
        b_sui.connect("clicked", lambda w: self.webview_actuelle().go_forward())
        self.btn_reload.connect("clicked", self.actualiser_page)
        b_fic.connect("clicked", self.ouvrir_dialogue_fichier)
        self.url_bar.connect("activate", self.valider_barre)
        self.url_bar.connect("focus-in-event", lambda w, e: GLib.idle_add(w.select_region, 0, -1) and False)
        self.tab_notebook.connect("switch-page", self.changement_onglet)
        self.connect("style-updated", self.sur_changement_theme)

        dep = sys.argv.pop(1) if len(sys.argv) > 1 else self.url_accueil
        self.ajouter_onglet(self.normaliser_adresse(dep))
    def generer_css_systeme(self):
        ctx = self.get_style_context()
        bg, fg = ctx.get_background_color(Gtk.StateFlags.NORMAL), ctx.get_color(Gtk.StateFlags.NORMAL)
        ectx = self.url_bar.get_style_context()
        ebg, efg = ectx.get_background_color(Gtk.StateFlags.NORMAL), ectx.get_color(Gtk.StateFlags.NORMAL)
        bctx = self.btn_reload.get_style_context()
        bbg, bfg = bctx.get_background_color(Gtk.StateFlags.NORMAL), bctx.get_color(Gtk.StateFlags.NORMAL)
        fd = ctx.get_font(Gtk.StateFlags.NORMAL)
        f, s = fd.get_family(), int(fd.get_size() / Pango.SCALE)
        rgba = lambda c: "rgba({},{},{},{:.2f})".format(int(c.red*255), int(c.green*255), int(c.blue*255), c.alpha)
        css = (
            'html,body{{background-color:{bg};color:{fg};font-family:"{f}",sans-serif;font-size:{s}pt;}}\n'
            'input,textarea,select{{background-color:{ebg};color:{efg};border:1px solid {fg};font-family:"{f}",sans-serif;padding:4px;border-radius:3px;}}\n'
            'button,input[type="submit"],input[type="button"]{{background-color:{bbg};color:{bfg};border:1px solid {fg};font-family:"{f}",sans-serif;padding:4px 10px;border-radius:3px;}}'
        ).format(bg=rgba(bg), fg=rgba(fg), ebg=rgba(ebg), efg=rgba(efg), bbg=rgba(bbg), bfg=rgba(bfg), f=f, s=s)
        return "data:text/css;charset=utf-8;base64," + base64.b64encode(css.encode("utf-8")).decode("ascii")

    def sur_changement_theme(self, widget):
        nc = self.generer_css_systeme()
        if nc != self.css_os_uri:
            self.css_os_uri = nc
            for i in range(self.notebook.get_n_pages()):
                wv = self.notebook.get_nth_page(i).get_child()
                wv.get_settings().set_property("user-stylesheet-uri", self.css_os_uri)
                wv.reload()

    def actualiser_page(self, widget):
        self.sur_changement_theme(self)
        self.webview_actuelle().reload()

    def configurer_webview(self, wv):
        st = wv.get_settings()
        for k, v in [("enable-javascript", True), ("enable-html5-local-storage", True), ("enable-file-access-from-file-uris", True), ("user-stylesheet-uri", self.css_os_uri)]:
            try: st.set_property(k, v)
            except Exception: pass

    def normaliser_adresse(self, t):
        t = t.strip()
        if not t: return self.url_accueil
        ch = os.path.expanduser(t)
        if t.startswith("file://"): return t
        if os.path.exists(ch): return "file://" + os.path.abspath(ch)
        if t.startswith("http://") or t.startswith("https://"): return t
        if "." not in t or " " in t:
            return "http://frogfind.com" + chr(63) + "q=" + quote_plus(t)
        return "http://" + t
    def ouvrir_dialogue_fichier(self, widget):
        d = Gtk.FileChooserDialog(title="Ouvrir un fichier HTML", parent=self, action=Gtk.FileChooserAction.OPEN)
        d.add_buttons(Gtk.STOCK_CANCEL, Gtk.ResponseType.CANCEL, Gtk.STOCK_OPEN, Gtk.ResponseType.OK)
        if d.run() == Gtk.ResponseType.OK: self.charger_dans_onglet_actuel(d.get_uri())
        d.destroy()

    def ajouter_onglet(self, url):
        self.en_cours = True
        sc = Gtk.ScrolledWindow()
        wv = WebKit.WebView()
        self.configurer_webview(wv)
        sc.add(wv)
        idx = self.notebook.append_page(sc, None)
        sc.show_all()

        dummy = Gtk.Box()
        tb = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=6)
        lbl = Gtk.Label(label="Nouvel onglet")
        bf = Gtk.Button(label="✖"); bf.set_relief(Gtk.ReliefStyle.NONE)
        tb.pack_start(lbl, True, True, 0); tb.pack_start(bf, False, False, 0); tb.show_all()

        # Insere le nouvel onglet juste avant l onglet "+"
        self.tab_notebook.insert_page(dummy, tb, idx)
        self.tab_notebook.show_all()
        self.tab_notebook.set_current_page(idx)
        self.notebook.set_current_page(idx)
        self.en_cours = False

        bf.connect("clicked", self.fermer_onglet, sc, dummy)
        wv.connect("notify::load-status", self.maj_statut, lbl)
        wv.connect("notify::uri", self.maj_url, lbl)
        wv.connect("notify::title", self.maj_titre, lbl)
        wv.connect("create-web-view", lambda w, f: self.ajouter_onglet("about:blank"))

        wv.load_uri(url)
        return wv

    def fermer_onglet(self, btn, sc, dummy):
        if self.notebook.get_n_pages() > 1:
            self.en_cours = True
            idx = self.notebook.page_num(sc)
            self.tab_notebook.remove_page(idx)
            self.notebook.remove_page(idx)
            nouvel_idx = min(idx, self.notebook.get_n_pages() - 1)
            self.tab_notebook.set_current_page(nouvel_idx)
            self.notebook.set_current_page(nouvel_idx)
            self.en_cours = False
            self.changement_onglet(self.tab_notebook, None, nouvel_idx)

    def changement_onglet(self, nb, page, num):
        if self.en_cours: return
        # Si l utilisateur clique sur l onglet "+", cree un nouvel onglet
        if num == self.notebook.get_n_pages():
            GLib.idle_add(lambda: self.ajouter_onglet(self.url_accueil) and False)
            return
        self.notebook.set_current_page(num)
        wv = self.notebook.get_nth_page(num).get_child()
        uri = wv.get_uri()
        if uri: self.url_bar.set_text(uri)
        self.set_title(self.obtenir_nom(wv) + " - Web Browser")

    def webview_actuelle(self):
        return self.notebook.get_nth_page(self.notebook.get_current_page()).get_child()

    def charger_dans_onglet_actuel(self, url):
        self.url_bar.set_text(url); self.webview_actuelle().load_uri(url)

    def valider_barre(self, widget):
        self.charger_dans_onglet_actuel(self.normaliser_adresse(self.url_bar.get_text()))

    def obtenir_nom(self, wv):
        t = wv.get_title()
        if t and t.strip(): return t.strip()
        u = wv.get_uri() or ""
        c = unquote(u.split("?").pop(0).split("#").pop(0)).rstrip("/")
        return os.path.basename(c) or u or "Nouvel onglet"

    def maj_statut(self, wv, p, lbl):
        if wv.get_load_status() in (WebKit.LoadStatus.PROVISIONAL, WebKit.LoadStatus.COMMITTED, WebKit.LoadStatus.FAILED):
            u = wv.get_uri() or ""
            n = os.path.basename(unquote(u.split("?").pop(0).split("#").pop(0)).rstrip("/")) or u or "Chargement..."
            lbl.set_text(n.__getitem__(slice(0, 18)))
            if wv == self.webview_actuelle(): self.set_title(n + " - Web Browser")

    def maj_url(self, wv, p, lbl):
        u = wv.get_uri()
        if u and wv == self.webview_actuelle(): self.url_bar.set_text(u)
        self.maj_titre(wv, p, lbl)

    def maj_titre(self, wv, p, lbl):
        n = self.obtenir_nom(wv)
        lbl.set_text(n.__getitem__(slice(0, 18)))
        if wv == self.webview_actuelle(): self.set_title(n + " - Web Browser")

win = WebBrowser(); win.show_all(); Gtk.main()
PY
