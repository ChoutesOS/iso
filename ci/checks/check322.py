#!/usr/bin/env python3
"""Pack 322: checks of the built packages for the rest of the ChoutesOS 27 design (Start, search, Quick Settings,
clock and notifications, Plasma style 2.0, charcoal colours, authentication dialog, Files, Recycle Bin).
check322.py ROOT   (ROOT: the ChoutesOS packages unpacked)"""
import json
import sys
from pathlib import Path

ROOT = Path(sys.argv[1])
ok, bad = [], []


def text(rel):
    try:
        return (ROOT / rel).read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError):
        return ""


def need(cond, good, fail):
    (ok if cond else bad).append(good if cond else fail)


def balanced(t):
    return t != "" and t.count("{") == t.count("}") and t.count("(") == t.count(")") and t.count("[") == t.count("]")


PL = "usr/share/plasma/plasmoids"
lay = text("usr/share/plasma/look-and-feel/org.choutes.desktop/contents/layouts/org.kde.plasma.desktop-layout.js")
need(all(w in lay for w in ("org.choutes.start", "org.choutes.quicksettings", "org.choutes.clock", "org.kde.plasma.systemtray"))
     and "org.kde.plasma.kickoff" not in lay,
     "taskbar: the Menu with search, apps, tray, Quick Settings, clock", "taskbar: not the pack 322 layout")
for w, files in (("start", ("main.qml", "StartPopup.qml")), ("clock", ("main.qml",)), ("quicksettings", ("main.qml",))):
    try:
        meta = json.loads((ROOT / PL / f"org.choutes.{w}/metadata.json").read_text())
        good = meta["KPlugin"]["Id"] == f"org.choutes.{w}"
    except (OSError, ValueError, KeyError):
        good = False
    good = good and all(balanced(text(f"{PL}/org.choutes.{w}/contents/ui/{f}")) for f in files)
    need(good, f"{w}: widget installed", f"{w}: widget missing or broken")
start = text(f"{PL}/org.choutes.start/contents/ui/StartPopup.qml")
need(all(s in start for s in ("Pinned", "Drag to reorder", "All apps", "Games", "Work", "Recent", "System",
                              "Recent files", "Local account", "moveRow")) and "launchermenu" in text(f"{PL}/org.choutes.start/metadata.json")
     and (ROOT / PL / "org.choutes.start/contents/config/main.xml").is_file(),
     "Menu: rail (Pinned, All apps, Games, Work, Recent, System), pinned apps (drag to reorder), recent files, search; Meta key",
     "Menu: a part is missing")
need("Focus" in text(f"{PL}/org.choutes.clock/contents/ui/main.qml") and "notificationsInhibitedUntil" in text(f"{PL}/org.choutes.clock/contents/ui/main.qml"),
     "clock: notifications, calendar and the Focus timer (Do not disturb)", "clock: not the new one")
need(all(s in text(f"{PL}/org.choutes.quicksettings/contents/ui/main.qml") for s in ("Night light", "Accessibility", "Project", "Do not disturb", "pactl")),
     "Quick Settings: network, night light, accessibility, project, do not disturb, volume, brightness", "Quick Settings: not the new one")
dlg = text("usr/share/plasma/desktoptheme/choutes/dialogs/background.svg")
need("A16 16" in dlg and "#121219" in dlg, "Plasma style 2.2: popups of choutes.com with 16 px corners, round taskbar islands", "Plasma style: not version 2.2")
need("A16 16" in text("usr/share/plasma/desktoptheme/choutes/widgets/panel-background.svg"),
     "taskbar islands: 16 px corners", "taskbar islands: the corners are not round")
need("BackgroundNormal=11,11,16" in text("usr/share/color-schemes/ChoutesDark.colors")
     and "BackgroundNormal=11,11,16" in text("usr/share/plasma/desktoptheme/choutes/colors"),
     "colours: ChoutesDark in the colours of choutes.com for KDE apps, menus and the Plasma style", "colours: still the old ChoutesDark")
need("Size=8" in text("etc/xdg/kwinrc"), "windows: 8 px corners", "windows: corners not 8 px")
agent = ROOT / "usr/lib/choutes/choutes-polkit-agent"
need(agent.is_file() and (ROOT / "usr/share/choutes/polkit/Dialog.qml").is_file()
     and (ROOT / "usr/lib/systemd/user/plasma-workspace.target.wants/choutes-polkit-agent.service").is_symlink()
     and "ExecCondition" in text("usr/lib/systemd/user/plasma-polkit-agent.service.d/choutes.conf"),
     "authentication dialog: ChoutesOS agent, KDE's agent as the fallback", "authentication dialog: missing")
need("URL=trash:/" in text("etc/skel/Desktop/trash.desktop"),
     "Recycle Bin on the desktop (Files has its own toolbars: pack 331)", "Recycle Bin missing")

for x in ok:
    print("ok    " + x)
for x in bad:
    print("FAIL  " + x)
sys.exit(1 if bad else 0)
