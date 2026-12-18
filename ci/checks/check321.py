#!/usr/bin/env python3
"""Pack 321: checks of the built packages for the look of the ChoutesOS 27 design (every part, not only
the installer). check321.py ROOT   (ROOT: the ChoutesOS packages unpacked)"""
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


# 1. ChoutesOS Setup
B = "usr/share/calamares/branding/choutes"
side, nav = text(f"{B}/calamares-sidebar.qml"), text(f"{B}/calamares-navigation.qml")
need("ChoutesOS Setup" in side and all(s in side for s in ("Region", "Network", "Disk", "Account", "Privacy", "Desktop", "Install")),
     "Setup: the steps at the top (Region - Network - Disk - Account - Privacy - Desktop - Install)", "Setup: the step bar is not the new one")
need("sidebar: qml,top" in text(f"{B}/branding.desc") and "navigation: qml,bottom" in text(f"{B}/branding.desc"),
     "Setup: steps at the top, buttons at the bottom", "Setup: branding.desc is not the new one")
pages = ["SetupPage", "welcome", "network", "location", "keyboard", "privacy", "desktop", "summaryq", "show", "finished"]
need(all(balanced(text(f"{B}/{p}.qml")) for p in pages) and balanced(nav) and balanced(side),
     f"Setup: {len(pages)} pages, every bracket closed", "Setup: a page is missing or has an open bracket")
need("cannot be brought back" in text(f"{B}/summaryq.qml"),
     "Setup: Ready to install warns before the disk is erased", "Setup: Ready to install has no warning")
need("Installing ChoutesOS" in text(f"{B}/show.qml") and "ChoutesOS is installed" in text(f"{B}/finished.qml"),
     "Setup: Installing and Finished pages", "Setup: Installing or Finished is not the new page")
cal = text("etc/calamares/settings.conf")
show = cal.split("sequence:")[1].split("- exec:")[0] if "sequence:" in cal else ""
need(any(u in show for u in ("  - usersq\n", "  - users\n")) and all(s in show for s in ("  - notesqml@privacy\n", "  - notesqml@desktop\n")),
     "Setup: Account, Privacy and Desktop steps", "Setup: the Account, Privacy or Desktop step is missing")
need("TaskbarStyle" in text("usr/lib/choutes/calamares/choices.sh") and "first_user" in text("usr/lib/choutes/calamares/post-install.sh"),
     "Setup: the Desktop step and the account reach the new system (no second account question)",
     "Setup: the choices of the steps do not reach the new system")

# 2. taskbar and Start
lay = text("usr/share/plasma/look-and-feel/org.choutes.desktop/contents/layouts/org.kde.plasma.desktop-layout.js")
need("choutesTaskbar(choutesStyle(), choutesPins())" in lay and "org.choutes.start" in lay and balanced(lay),
     "taskbar: three floating islands (ChoutesOS logo and search, apps, tray and clock)", "taskbar: the layout is not the new one")
for w in ("searchbox", "taskview"):
    meta = ROOT / f"usr/share/plasma/plasmoids/org.choutes.{w}/metadata.json"
    try:
        good = json.loads(meta.read_text())["KPlugin"]["Id"] == f"org.choutes.{w}"
    except (OSError, ValueError, KeyError):
        good = False
    need(good and balanced(text(f"usr/share/plasma/plasmoids/org.choutes.{w}/contents/ui/main.qml")),
         f"taskbar: the {w} widget", f"taskbar: the {w} widget is missing")
need((ROOT / "usr/lib/choutes/taskbar-style").is_file() and (ROOT / "usr/share/choutes/taskbar.js").is_file()
     and (ROOT / "usr/lib/choutes/settings-action").is_file(),
     "taskbar: Reset the taskbar in Settings > Personalization", "taskbar: the reset is missing")

# 3. Settings
apps = "usr/share/choutes/apps"
prog = text("usr/lib/choutes/apps/choutes-apps")
need("# ===== Pack 321: Settings in the ChoutesOS 27 design" in prog
     and all(t in prog for t in ('"Bluetooth & devices"', '"Network & internet"', '"Privacy & security"', '"ChoutesOS Update"')),
     "Settings: the categories of the pictures (Home, System, Bluetooth & devices, ... ChoutesOS Update)", "Settings: the categories are not the new ones")
need("Find a setting" in text(f"{apps}/Settings.qml") and "Your device" in text(f"{apps}/OverviewPage.qml"),
     "Settings: the left column with Find a setting; Home with Your device", "Settings: the pages are not the new ones")
need('"bg": "#0B0B10"' in prog, "ChoutesOS apps: the colours of choutes.com", "ChoutesOS apps: the colours are the old ones")

# 4. Software
store = text(f"{apps}/Store.qml")
need("// pack 321: ChoutesOS 27 look" in store and "component TileCard" in store and "Search apps and games" in store and balanced(store),
     "Software: rail, chips, rows of tiles, the application as a card on the left", "Software: not the new look")

# 5. Task Manager
tm = text(f"{apps}/TaskManager.qml")
need(balanced(tm) and all(s in tm for s in ("Processes", "Performance", "Startup apps", "Users", "Details", "Services"))
     and 'APPS_QML["taskmanager"]' in prog and "--app taskmanager" in text("usr/lib/choutes/task-manager"),
     "Task Manager: Processes, Performance, Startup apps, Users, Details, Services (from /proc)", "Task Manager: missing")
need("NoDisplay" not in text("usr/share/applications/org.choutesos.taskmanager.desktop")
     and "Ctrl+Shift+Esc" in text("usr/share/applications/org.choutesos.taskmanager.desktop"),   # pack 338: the window's own launcher
     "Task Manager: in the menu and on Ctrl+Shift+Esc", "Task Manager: not in the menu")

# 6. login and lock screens, Files
sd = text("usr/share/sddm/themes/choutes/Main.qml")
need("Press a key or click to sign in" in sd and "sddm.login(" in sd and "confirm.ask(button.action)" in sd and balanced(sd),
     "login screen: the lock picture, then the picture, name and password; Restart and Shut down ask", "login screen: not the new one")
lk = text("usr/share/choutes/lockscreen/ChoutesLock.qml")
need("pack 321: lock picture first" in lk and "authenticator.respond" in lk and balanced(lk),
     "lock screen: the lock picture first; the password is still checked by Plasma", "lock screen: not the new one")
need("[ChoutesOS]" in text("etc/xdg/dolphinrc") and "ViewMode=1" in text("etc/skel/.local/share/dolphin/view_properties/global/.directory"),
     "Files: no menu bar, details view", "Files: the settings of the pictures are missing")

for x in ok:
    print("ok    " + x)
for x in bad:
    print("FAIL  " + x)
sys.exit(1 if bad else 0)
