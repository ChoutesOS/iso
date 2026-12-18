#!/usr/bin/env python3
"""Pack 336: Setup. Usage: check336.py ROOT"""
import sys
from pathlib import Path

ROOT = Path(sys.argv[1])
B = ROOT / "usr/share/calamares/branding/choutes"
bad = 0


def need(ok, good, fail):
    global bad
    print(("ok    " if ok else "FAIL  ") + (good if ok else fail))
    bad += 0 if ok else 1


def text(p):
    try:
        return p.read_text(encoding="utf-8")
    except OSError:
        return ""


nav, side = text(B / "calamares-navigation.qml"), text(B / "calamares-sidebar.qml")
need("id: toolChips" in nav and "anchors.bottom: toolsButton.top" not in nav,
     "Setup: the Tools open as buttons inside the bottom bar", "Setup: the Tools menu is still outside the bottom bar")
need("stageAt: [0, 0, 0, 1, 2, 3, 4, 5, 6, 6, 7]" in side, "Setup: a tick on every step that is done",
     "Setup: the steps are not marked by page")
show = text(ROOT / "etc/calamares/settings.conf").split("- exec:")[0]
need("  - welcomeq\n  - localeq\n  - keyboardq\n  - notesqml@network\n  - partition\n" in show,
     "Setup: the pages in the order of the steps (Region, Network, Disk, ...)", "Setup: the page order does not follow the steps")
pw = [f for f in ("usersq.qml", "network-body.qml") if 'shown ? "eye-off" : "eye"' in text(B / f)]
need(not pw and '"conceal" : "reveal"' in text(B / "usersq.qml") and '"conceal" : "reveal"' in text(B / "network-body.qml"),
     "Setup: passwords with the graphical ChoutesOS show/hide sign (B19/B20)", f"Setup: an eye picture or text still in {pw}")
sys.exit(1 if bad else 0)
