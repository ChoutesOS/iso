"""ChoutesOS 27 checks of VBUG-08 (the installation is offline, one kernel, no online wording), VBUG-09 (one
"Find a setting" in Settings) and VBUG-10 (no generic Plasma entries in the right-click menus).
   check342.py ROOT PACKAGE-SOURCES      ROOT: every package unpacked; PACKAGE-SOURCES: packages/ of ChoutesOS/packages"""
import re
import sys
import tarfile
from pathlib import Path

ROOT, SRC = Path(sys.argv[1]), Path(sys.argv[2])
fails = 0


def need(ok, good, bad):
    global fails
    print(("ok    " if ok else "FAIL  ") + (good if ok else bad))
    fails += not ok


def text(rel):
    p = ROOT / rel
    return p.read_text(errors="replace") if p.is_file() else ""


def code(t):
    """The text without QML/JS comments, so a comment that names an old wording does not count."""
    return re.sub(r"/\*.*?\*/", "", re.sub(r"//[^\n]*", "", t), flags=re.S)


# ---- VBUG-08: the installer --------------------------------------------------------------------------------------
B = "usr/share/calamares/branding/choutes"
pages = {n: code(text(f"{B}/{n}")) for n in ("network.qml", "network-body.qml", "summaryq.qml", "show.qml")}
need(all(pages.values()), "VBUG-08: the installer pages are there", f"VBUG-08: missing {[n for n, t in pages.items() if not t]}")
old = re.compile(r"newest (updates|fixes)|chosen for this processor|x86-64-v3|ChoutesOS (Modern|LTS)|from Flathub", re.I)
wording = [n for n, t in pages.items() if old.search(t)]
need(not wording, "VBUG-08: no online, Flathub or per-processor kernel wording in the installer",
     f"VBUG-08: old wording in {wording}")
need('setValue("networkPending", false)' in pages["network-body.qml"],
     "VBUG-08: no connection is needed to go on", "VBUG-08: the Network page can hold up the installation")
upd = [l for l in text("etc/calamares/modules/shellprocess-onlineupdate.conf").splitlines() if not l.lstrip().startswith("#")]
need(any('"/usr/bin/true"' in l for l in upd) and not any("online-update" in l for l in upd),
     "VBUG-08: the last step downloads nothing", "VBUG-08: the last step still runs online-update")

# ---- VBUG-09: one search in Settings -----------------------------------------------------------------------------
apps = "usr/share/choutes/apps"
overview = code(text(f"{apps}/OverviewPage.qml"))
need(bool(overview) and "TextField" not in overview and "Find a setting" not in overview
     and "Find a setting" in text(f"{apps}/Settings.qml"),
     "VBUG-09: Settings (QML) has one Find a setting, in the sidebar", "VBUG-09: Settings Home has a second search")
need('g.key !== "updates"' in overview and 'settingsHost.show("updates")' in overview,
     "VBUG-09: the Home update card opens the one ChoutesOS Update page", "VBUG-09: Home duplicates the update page")
tars = sorted((SRC / "choutesos-desktop").glob("choutesos-desktop-*.tar.gz"))
main = ""
if len(tars) == 1:
    with tarfile.open(tars[0]) as t:
        for m in t.getmembers():
            if m.isfile() and m.name.endswith("apps/settings/src/main.rs"):
                main = t.extractfile(m).read().decode("utf-8", "replace")
need(main.count("search_field(") == 1 and "fn find(" in main,
     "VBUG-09: the Rust Settings has one working Find a setting", "VBUG-09: the Rust Settings has no search, or two")

# ---- VBUG-10: right-click menus ---------------------------------------------------------------------------------
lay = text("usr/share/plasma/look-and-feel/org.choutes.desktop/contents/layouts/org.kde.plasma.desktop-layout.js")
need(re.search(r"^locked = true;", lay, re.M) is not None, "VBUG-10: the panels are locked", "VBUG-10: the panels are not locked")
need("plasma/allow_configure_when_locked=false" in text("etc/xdg/kdeglobals"),
     "VBUG-10: no Configure entries on locked panels", "VBUG-10: Configure entries stay on locked panels")
widgets = ("start", "quicksettings", "clock", "searchbox", "taskview")
bare = [w for w in widgets
        if "hideGenericActions" not in text(f"usr/share/plasma/plasmoids/org.choutes.{w}/contents/ui/main.qml")]
need(not bare, "VBUG-10: every ChoutesOS widget hides Configure and Show Alternatives",
     f"VBUG-10: widgets with the generic entries: {bare}")
start = code(text("usr/share/plasma/plasmoids/org.choutes.start/contents/ui/main.qml"))
need("Plasmoid.contextualActions" in start and 'i18n("Settings")' in start,
     "VBUG-10: the ChoutesOS logo has the ChoutesOS right-click menu", "VBUG-10: the logo has no ChoutesOS menu")

print(f"check342: {fails} failed")
sys.exit(1 if fails else 0)
