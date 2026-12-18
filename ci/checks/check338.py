#!/usr/bin/env python3
"""Pack 338: checks of the fixes of the owner's test of pack 337 and of VBUG-01 to VBUG-10 (ChoutesOS 27 master
package), in the extracted packages. Usage: check338.py ROOT"""
import sys
from pathlib import Path

ROOT = Path(sys.argv[1])
bad = 0


def need(ok, good, fail):
    global bad
    print(("ok    " if ok else "FAIL  ") + (good if ok else fail))
    bad += 0 if ok else 1


def text(rel):
    try:
        return (ROOT / rel).read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


PL = "usr/share/plasma/plasmoids"
sp = text(f"{PL}/org.choutes.start/contents/ui/StartPopup.qml")
need("readonly property bool searchMode: startApplet.searchFirst" in sp and "        visible: popup.searchMode\n        anchors.left: parent.left" in sp
     and "        id: rail\n        visible: !popup.searchMode" in sp,
     "Menu: no search field; the search box opens Search only (VBUG-04/05)", "Menu: still a search field in the Menu")
masks = {"Menu": sp, "login": text("usr/share/sddm/themes/choutes/Avatar.qml"), "lock": text("usr/share/choutes/lockscreen/ChoutesLock.qml")}
need(all("maskSource: faceMask" in t and "import QtQuick.Effects" in t for t in masks.values()),
     "account picture: round in the Menu, on the login and on the lock screen (VBUG-05)",
     f"account picture: not masked in {[k for k, t in masks.items() if 'maskSource: faceMask' not in t]}")
qs = text(f"{PL}/org.choutes.quicksettings/contents/ui/main.qml")
glyphs = sorted((ROOT / PL / "org.choutes.quicksettings/contents/ui/glyphs").glob("*/*.svg"))
need(len(glyphs) == 32 and "qs.glyph(" in qs and qs.count("isMask: true") <= 1,
     f"Quick Settings: {len(glyphs)} ChoutesOS glyphs, no theme icons drawn as white squares (VBUG-01)", "Quick Settings: glyphs missing")
need("qs.hasBacklight && qs.brightnessMax" in qs and "NightLight" in qs,
     "Quick Settings: brightness only with a backlight, the real Night light state", "Quick Settings: brightness or Night light")
lay = text("usr/share/plasma/look-and-feel/org.choutes.desktop/contents/layouts/org.kde.plasma.desktop-layout.js")
need('writeConfig("iconSpacing", 0)' in lay and "locked = true;" in lay and "org.choutesos.taskmanager.desktop" in lay
     and '"org.kde.plasma.devicenotifier"]);' in lay,
     "taskbar: apps close together, panels locked, one Task Manager, no second tray icons (VBUG-04/10)", "taskbar: the layout is not the new one")
need("plasma/allow_configure_when_locked=false" in text("etc/xdg/kdeglobals"),
     "taskbar: no Configure / Show Alternatives / Panel Configuration for everyday use (VBUG-10)", "kdeglobals: panel restriction missing")
fix = text("usr/lib/choutes/desktop-fix")
need("hiddenItems" in fix and "Exec=/usr/lib/choutes/desktop-fix" in text("etc/xdg/autostart/choutes-desktop-fix.desktop"),
     "taskbar: the desktop fix at login (existing accounts too)", "taskbar: the desktop fix is missing")
need("pack 338" in text("usr/share/icons/hicolor/scalable/apps/choutes-store.svg"), "Software: the ChoutesOS tile icon",
     "Software: the old icon")
need("CHOUTES_BOOT_SETUP_LOOP" in text("usr/lib/choutes/boot-setup") and "choutes-boot-splash.again" in text("usr/lib/choutes/greeter-sync"),
     "boot screen: follows a late change of Light or Dark", "boot screen: the Light/Dark race is not fixed")
cal = text("etc/calamares/settings.conf")
execs = cal.split("- exec:")[1].split("- show:")[0] if "- exec:" in cal else ""
show = text("usr/share/calamares/branding/choutes/show.qml")
need("online-update.sh" not in "\n".join(l for l in text("etc/calamares/modules/shellprocess-onlineupdate.conf").splitlines() if not l.lstrip().startswith("#")) and "Flathub" not in show and "Nothing is downloaded" in show,
     "Setup: offline installation, the progress shows the real stages (VBUG-08)", "Setup: the installation still downloads")
ui = ROOT / "usr/share/choutes/ui"
css, sset, ssw = (ui / "css/ui.css").read_text(), (ui / "js/settings.js").read_text(), (ui / "js/software.js").read_text()
need(".page-in.wide { max-width: none; }" in css and "margin: 0 auto" in css,
     "ChoutesOS app: pages use the window width (maximized, full screen)", "ChoutesOS app: pages keep a fixed width")
need('id="homesearch"' not in sset, "Settings: one search (VBUG-09)", "Settings: two searches on Home")
need("ChoutesOS itself" not in ssw and "sysupd" not in ssw, "Software Library: app updates only (VBUG-07)",
     "Software Library still explains ChoutesOS updates")
upd = text("usr/lib/choutes/ui/cui/update.py")
need("GAME_ROWS" in upd and 'kind == "apps"' in upd and "is_app(c)" in upd,
     "Software: Home, Apps and Games are different pages; the Library shows apps, not packages", "Software: pages are the same")
need("popMenu(r.left, r.bottom + 4" in text("usr/share/choutes/ui/js/core.js"),
     "ChoutesOS app: drop-down lists in the ChoutesOS style", "ChoutesOS app: native drop-down lists")
sys.exit(1 if bad else 0)
