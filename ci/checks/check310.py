#!/usr/bin/env python3
"""Pack 310: checks of the built packages (unpacked in ROOT) for what pack 310 adds.
check310.py ROOT"""
import re
import sys
from pathlib import Path

ROOT = Path(sys.argv[1])
ok, bad = [], []


def need(cond, good, fail):
    (ok if cond else bad).append(good if cond else fail)


def text(p):
    try:
        return (ROOT / p).read_text(encoding="utf-8")
    except OSError:
        return ""


apps = ROOT / "usr/share/choutes/apps"
pages = ["Settings", "ModulesPage", "OverviewPage", "UpdatesPage", "DriverManagerPage", "KernelManagerPage",
         "RestorePointsPage", "CleanerPage", "SystemHealthPage", "WindowsAppsPage"]
missing = [p for p in pages if not (apps / f"{p}.qml").is_file()]
need(not missing, f"Settings: the window and its {len(pages) - 1} kinds of pages", f"Settings pages missing: {missing}")
for p in pages[3:]:
    t = text(f"usr/share/choutes/apps/{p}.qml")
    need(t.count("{") == t.count("}") and "\nWindow {" not in t and 'objectName: "page"' in t,
         f"{p}: a page, not a window", f"{p}: not a page")
need((ROOT / "usr/bin/choutesos-settings").is_file() and "Name=Settings" in text("usr/share/applications/choutesos-settings.desktop"),
     "Settings in the menu (choutesos-settings)", "the Settings launcher is missing")
need("systemsettings.desktop" in text("etc/xdg/menus/applications-merged/choutesos-settings.menu"),
     "one Settings in the menu (KDE System Settings hidden there)", "KDE System Settings is not hidden from the menu")
for tool in ("choutes-drivers", "choutes-kernel-manager", "choutes-restore-points", "choutes-cleaner", "choutes-system-health"):
    need("NoDisplay=true" in text(f"usr/share/applications/{tool}.desktop"), f"{tool}: in Settings, not in the menu",
         f"{tool} is still a separate application in the menu")
launcher = text("usr/bin/choutes-driver-manager")
need('"choutes-driver-manager": "drivers"' in launcher and '"--app", "settings"' in launcher,
     "the old tool commands open their Settings page", "the old tool commands do not open Settings")
layout = text("usr/share/plasma/look-and-feel/org.choutes.desktop/contents/layouts/org.kde.plasma.desktop-layout.js")
need("choutesos-settings.desktop" in layout and "systemsettings.desktop" not in layout, "panel: Settings is ChoutesOS Settings",
     "panel: KDE System Settings is still pinned")
names = text("usr/lib/choutes/app-names")
need('"org.kde.gwenview": ("Photos"' in names and (ROOT / "usr/share/libalpm/hooks/zz-choutesos-app-names.hook").is_file()
     and (ROOT / "usr/lib/systemd/system/multi-user.target.wants/choutesos-app-names.path").is_symlink()
     and "/var/lib/choutes/app-names" in text("etc/xdg/plasma-workspace/env/choutesos-app-names.sh"),
     "launcher names: Photos, Music, Media Player, ... (made from the applications' own launchers)", "launcher names are not installed")
icons = sorted(p.stem for p in (ROOT / "usr/share/icons/hicolor/scalable/apps").glob("choutesos-*.svg"))
need(len(icons) >= 9, f"ChoutesOS launcher icons: {', '.join(icons)}", f"launcher icons missing: {icons}")
kernel = text("usr/lib/choutes/kernel")
need("KERNEL=linux-choutes" in kernel and "-nvidia-" in kernel and "V3=" not in kernel,
     "kernel helper: one kernel, linux-choutes; NVIDIA follows (pack 339)", "kernel helper still has two kernels")
hook = text("usr/share/libalpm/hooks/choutes-grub-quiet.hook")
need("Target = linux-choutes" in hook, "boot menu hook: linux-choutes", "boot menu hook: linux-choutes missing")
online = text("usr/lib/choutes/calamares/install-kernel.sh")   # pack 339: one kernel from the medium
need("kernel=linux-choutes" in online and "/opt/choutes-private/kernels" in online and "choutesos-modern" not in online.split("old=()")[0],
     "installer: linux-choutes from the medium", "installer: kernel step not changed")
for x in ok:
    print("ok    " + x)
for x in bad:
    print("FAIL  " + x)
sys.exit(1 if bad else 0)
