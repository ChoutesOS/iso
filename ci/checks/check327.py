#!/usr/bin/env python3
"""Pack 327: checks of the built packages: the new Setup, the ChoutesOS app (Settings, Software, Task Manager), the
authentication dialog that starts, no restart confirmation, the taskbar islands that hide, the Menu logo, the wallpaper,
the new cursors, frame and icons, and "Choutes Project" nowhere. check327.py ROOT [ISO-PROFILE]"""
import json
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(sys.argv[1])
PROFILE = Path(sys.argv[2]) if len(sys.argv) > 2 else None
ok, bad = [], []


def text(rel):
    try:
        return (ROOT / rel).read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError):
        return ""


def need(cond, good, fail):
    (ok if cond else bad).append(good if cond else fail)


# ---- Setup
B = "usr/share/calamares/branding/choutes"
cal = text("etc/calamares/settings.conf")
show = cal.split("sequence:")[1].split("- exec:")[0] if "sequence:" in cal else ""
execs = cal.split("- exec:")[1].split("- show:")[0] if "- exec:" in cal else ""
need(("  - usersq\n" in show and "  - usersq\n" in execs) or ("  - users\n" in show and "  - users\n" in execs),
     "Setup: the Account page (usersq, the ChoutesOS design)" if "usersq" in show else "Setup: the Account page (users: this Calamares has no usersq)",
     "Setup: the Account page is not in the show and exec lists")
need("shellprocess@kernelinstall" in execs and "online-update.sh" not in "\n".join(l for l in text("etc/calamares/modules/shellprocess-onlineupdate.conf").splitlines() if not l.lstrip().startswith("#")),
     "Setup: the ChoutesOS kernel from the medium; nothing is downloaded (offline installation, pack 338)",
     "Setup: no kernel step, or the installation still downloads")
need("shellprocess@bootnext" in execs and os.access(ROOT / "usr/lib/choutes/calamares/boot-next.sh", os.X_OK),
     "Setup: ChoutesOS is the next start (restarts into ChoutesOS by itself)", "Setup: the next start is not set")
ik = text("usr/lib/choutes/calamares/install-kernel.sh")
need("kernel=linux-choutes" in ik and "/opt/choutes-private/kernels" in ik
     and os.access(ROOT / "usr/lib/choutes/calamares/install-kernel.sh", os.X_OK),
     "Setup: the one ChoutesOS kernel (linux-choutes) from the medium, online and offline (pack 339)", "Setup: the kernel script is wrong")
ou = "\n".join(l for l in text("usr/lib/choutes/calamares/online-update.sh").splitlines() if not l.lstrip().startswith("#"))
need(ou and "linux-lts" not in ou and "choutesos-modern" not in ou, "Setup: online-update.sh installs no kernel", "Setup: online-update.sh still installs a kernel")
need('efiBootloaderId: "ChoutesOS"' in text("etc/calamares/modules/bootloader.conf"), "Setup: boot loader folder EFI/ChoutesOS", "Setup: EFI folder not ChoutesOS")
for f in ("usersq.qml", "Glyph.qml", "logo.svg", "log.svg", "SetupPage.qml", "show.qml", "finished.qml", "desktop.qml", "privacy.qml"):
    need((ROOT / B / f).is_file(), f"Setup: {f}", f"Setup: {f} missing")
sp = text(f"{B}/SetupPage.qml")
need("leftContent" in sp and "Canvas" in sp and "frameWidth" in sp and "leftPanel" not in sp, "Setup: one centred column, no empty side panel", "Setup: the side panel is still there")
sh = text(f"{B}/show.qml")
need("setup-slides" not in sh and "Show details" not in sh and "Installing ChoutesOS" in sh,
     "Setup: Installing without slides and without a second log button", "Setup: Installing still has slides or two log buttons")
nav = text(f"{B}/calamares-navigation.qml")
need('qsTr("Tools")' in nav and "networkPending" in nav and "launch" in nav, "Setup: a labelled Tools button", "Setup: the bottom bar is not the new one")
need("Restart now" in text(f"{B}/finished.qml") and "doRestart" in text(f"{B}/finished.qml"), "Setup: last page restarts by itself", "Setup: last page")
need('logo.svg' in text(f"{B}/calamares-sidebar.qml"), "Setup: the logo comes with the branding", "Setup: logo from a missing icon")

# ---- the ChoutesOS app
UI = ROOT / "usr/lib/choutes/ui"
methods = []
try:
    out = subprocess.run([sys.executable, "-I", str(UI / "choutesos-ui"), "--check"], capture_output=True, text=True, timeout=60,
                         env=dict(os.environ, CHOUTES_UI_LIB=str(UI)))
    methods = json.loads(out.stdout) if out.returncode == 0 else []
    if out.returncode:
        print(out.stderr[-2000:])
except (OSError, ValueError, subprocess.TimeoutExpired) as e:
    print(f"      {e}")
need(len(methods) > 150, f"ChoutesOS app: the backend loads ({len(methods)} methods)", "ChoutesOS app: the backend does not load")
calls = set()
for js in (ROOT / "usr/share/choutes/ui/js").glob("*.js"):
    calls |= set(re.findall(r'api\.call\("([A-Za-z0-9_.]+)"', js.read_text(encoding="utf-8")))
missing = sorted(calls - set(methods))
need(calls and not missing, f"ChoutesOS app: all {len(calls)} actions of the pages exist in the backend",
     f"ChoutesOS app: actions without backend: {', '.join(missing[:12])}")
need((ROOT / "usr/share/choutes/ui/index.html").is_file() and not (ROOT / "usr/share/choutes/ui/js/mock.js").exists(),
     "ChoutesOS app: the pages (no sample data)", "ChoutesOS app: the pages are missing or carry sample data")
need((ROOT / "usr/share/polkit-1/actions/org.choutes.ui.policy").is_file() and os.access(UI / "admin", os.X_OK),
     "ChoutesOS app: the administrator helper and its polkit action", "ChoutesOS app: the administrator helper is missing")
prog = text("usr/lib/choutes/apps/choutes-apps")
need("# ===== Pack 327: one ChoutesOS app =====" in prog and "/usr/lib/choutes/ui/choutesos-ui" in prog,
     "old windows (Welcome, tools, Settings, Software, Task Manager) open the ChoutesOS app", "the old windows still open")
hidden = [n for n in ("choutes-system-health", "choutes-restore-points", "choutes-game-center", "choutes-kernel-manager", "choutesos-android")
          if (ROOT / f"usr/share/applications/{n}.desktop").is_file() and "NoDisplay=true" not in text(f"usr/share/applications/{n}.desktop")]
need(not hidden, "menu: the separate tools are not shown (they are pages of Settings)", f"menu: still shown: {', '.join(hidden)}")
need("NoDisplay" not in text("usr/share/applications/choutesos-settings.desktop") and "NoDisplay" not in text("usr/share/applications/choutes-store.desktop"),
     "menu: Settings and Software", "menu: Settings or Software hidden")

# ---- desktop
need("confirmLogout=false" in text("etc/xdg/ksmserverrc"), "restart and shut down without the confirmation screen", "the confirmation screen is still on")
wants = ROOT / "usr/lib/systemd/user/plasma-workspace.target.wants/choutes-polkit-agent.service"
need(wants.is_symlink() and not (ROOT / "usr/lib/systemd/user/plasma-core.target.wants/choutes-polkit-agent.service").exists()
     and "WantedBy=plasma-workspace.target" in text("usr/lib/systemd/user/choutes-polkit-agent.service"),
     "authentication dialog: starts with the desktop (no ordering cycle)", "authentication dialog: service order")
dlg = text("usr/share/choutes/polkit/Dialog.qml")
need(dlg and "kirigami" not in dlg.lower() and "make changes to your device" not in dlg and "Allow" in dlg,
     "authentication dialog: the ChoutesOS design, QtQuick only", "authentication dialog: not the new one")
lay = text("usr/share/plasma/look-and-feel/org.choutes.desktop/contents/layouts/org.kde.plasma.desktop-layout.js")
tb = text("usr/share/choutes/taskbar.js")
need(lay.count('choutesIsland("') == 3 and 'p.hiding = "dodgewindows"' in lay and 'p.hiding = "dodgewindows"' in tb and "org.choutes.start" in lay,
     "taskbar: three islands that hide under windows and come back at the bottom edge", "taskbar: the islands do not hide")
need("wallpapers/Choutes/" in lay and "Image=Choutes\n" in text("usr/share/plasma/look-and-feel/org.choutes.desktop/contents/defaults") + "\n",
     "wallpaper: Choutes Night (Day with the light theme)", "wallpaper: not Choutes Night")
start = text("usr/share/plasma/plasmoids/org.choutes.start/contents/ui/main.qml")
need('Qt.resolvedUrl("logo.svg")' in start and (ROOT / "usr/share/plasma/plasmoids/org.choutes.start/contents/ui/logo.svg").is_file(),
     "Menu button: the ChoutesOS logo (comes with the widget)", "Menu button: the logo is missing")
need((ROOT / "usr/share/icons/hicolor/scalable/apps/choutesos.svg").is_file(), "the logo under the name choutesos", "no choutesos icon")
need("shadow-" not in text("usr/share/plasma/desktoptheme/choutes/widgets/panel-background.svg")
     and "shadow-" not in text("usr/share/plasma/desktoptheme/choutes-light/widgets/panel-background.svg"),
     "taskbar: island corners without the light notch", "taskbar: the panel still draws the corner shadow")
for t in ("ChoutesOS", "ChoutesOS-Light"):
    need("Version=2.0" in text(f"usr/share/aurorae/themes/{t}/metadata.desktop") and "TitleHeight=40" in text(f"usr/share/aurorae/themes/{t}/{t}rc"),
         f"window frame {t} 2.0", f"window frame {t} is the old one")
need("drawn for ChoutesOS" in text("usr/share/icons/ChoutesOS/index.theme"), "cursors 2.0", "cursors are the old ones")
for t in ("ChoutesOS-Icons", "ChoutesOS-Icons-Dark", "ChoutesOS-Icons-Light"):
    need((ROOT / f"usr/share/icons/{t}/index.theme").is_file(), f"icons: {t}", f"icons: {t} missing")
need(text("usr/share/icons/Choutes/index.theme").count("Inherits=ChoutesOS-Icons-Dark") == 1, "icons: ChoutesOS icons in the dark theme", "icons: not used")
need(text("usr/share/icons/Choutes-Light/index.theme").count("Inherits=ChoutesOS-Icons-Light") == 1, "icons: ChoutesOS icons in the light theme", "icons: not used (light)")

# ---- the old name, and names that must not be anywhere
left, foreign = [], []
OLD = "Choutes" + " Project"
FOREIGN = re.compile("cl" + "aude|anth" + "ropic", re.I)
for dirpath, dirnames, filenames in os.walk(ROOT):
    for name in filenames:
        p = Path(dirpath) / name
        if p.is_symlink():
            continue
        try:
            if p.stat().st_size > 4_000_000:
                continue
            data = p.read_bytes()
        except OSError:
            continue
        if b"\0" in data[:4096]:
            continue
        t = data.decode("utf-8", "replace")
        if OLD in t:
            for line in t.splitlines():
                if OLD in line and "Choutes Project <" not in line and "users.noreply.github.com" not in line \
                        and not line.startswith("VENDOR_NAME="):   # the maintainer in os-release
                    left.append(f"{p.relative_to(ROOT)}: {line.strip()[:120]}")
        if FOREIGN.search(t):
            foreign.append(str(p.relative_to(ROOT)))
need(not left, '"Choutes Project" nowhere (only the maintainer: signing key, os-release VENDOR_NAME)', f'"Choutes Project" still in {len(left)} lines, e.g. ' + "; ".join(left[:4]))
need(not foreign, "no foreign assistant names in the files", "a foreign name is in: " + ", ".join(foreign[:5]))
if PROFILE is not None:
    need(not (PROFILE / "airootfs/etc/systemd/system/choutes-remove-medium.service").exists()
         and not (PROFILE / "airootfs/usr/local/bin/choutes-remove-medium").exists(),
         "medium: no 'press ENTER' before the restart", "medium: still asks for ENTER")
    apps = (PROFILE / "applications.yaml").read_text(encoding="utf-8")
    need("- ui\n" in apps and "- icons\n" in apps and "- welcome\n" not in apps,
         "image: the ChoutesOS app and icons, no Welcome", "image: package list not changed")

for x in ok:
    print("ok    " + x)
for x in bad:
    print("FAIL  " + x)
sys.exit(1 if bad else 0)
