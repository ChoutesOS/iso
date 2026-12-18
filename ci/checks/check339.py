#!/usr/bin/env python3
"""Pack 339: checks of the second batch of ChoutesOS 27 master bug IDs, in the extracted packages.
Usage: check339.py ROOT"""
import os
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


PL = "usr/share/plasma/plasmoids/org.choutes.start/contents/ui"
main = text(f"{PL}/main.qml")
need("Plasmoid.contextualActions" in main and 'i18n("Task Manager")' in main and "/usr/lib/choutes/transition reboot" in main,
     "Menu: right-click on the logo gives the ChoutesOS menu (B18, B36)", "Menu: no ChoutesOS right-click menu")
need("Behavior on scale" in main and "boxArea.containsMouse ? 1.14" in main,
     "search box: the magnifier answers the pointer (B17, B50)", "search box: the magnifier does not move")
logo = text(f"{PL}/logo.svg")
need('viewBox="0 0 1024 1024"' in logo and "width: Math.round(parent.height * 0.62)\n                height: width" in main,
     "Menu: the ChoutesOS logo, square and undistorted (B14)", "Menu: the logo is missing or not square")
popup = text(f"{PL}/StartPopup.qml")
need("B42: the ChoutesOS power menu" in popup and 'i18n("Sleep")' in popup and "transition shutdown" in popup,
     "Menu: the ChoutesOS power menu: Lock, Sleep, Sign out, Restart, Shut down (B42)", "Menu: power menu not changed")
pill = "M 7.5 7 L 16.5 7 A 5 5 0 0 1 16.5 17"
need(pill in text("usr/share/sddm/themes/choutes/Glyph.qml") and pill in text("usr/share/choutes/lockscreen/ChoutesLock.qml")
     and "reveal.shown ? TextInput.Normal : TextInput.Password" in text("usr/share/sddm/themes/choutes/Main.qml"),
     "login and lock screen: show/hide with the ChoutesOS sign; the login has the button (B29, B30)", "show/hide of the password")
splash = text("usr/share/plasma/look-and-feel/org.choutes.desktop/contents/splash/Splash.qml")
need("Welcome!" in splash and "Signing out" not in splash and "Engine=KSplashQML" in text("etc/xdg/ksplashrc"),
     'login splash: the ChoutesOS mark and "Welcome!" (B31, B34)', "login splash missing")
tr = text("usr/lib/choutes/transition")
need(all(w in tr for w in ("Signing out", "Restarting", "Shutting down")) and os.access(ROOT / "usr/lib/choutes/transition", os.X_OK),
     "Signing out / Restarting / Shutting down screens (B32, B33, B35)", "transition screen missing")
kw = text("etc/xdg/kwinrc")
need("magiclampEnabled=true" in kw and "squashEnabled=false" in kw and "maximizeEnabled=true" in kw,
     "Magic Lamp for minimise, its own effect for maximise (B46, B47)", "window effects not set")
cur = text("usr/share/icons/ChoutesOS/index.theme")
need("old working set, B40" in cur and (ROOT / "usr/share/icons/ChoutesOS/cursors").is_dir(),
     "cursors: the old working ChoutesOS set (B40)", "cursors: not the old set")
bs = text("usr/lib/choutes/boot-setup")
need(".choutes-bak" in bs and "28b52ffd" in bs and "KillSignal=SIGCONT" in text("usr/lib/systemd/system/choutes-boot-splash.service"),
     "boot images: kept, checked and restored when cut; finished before a restart (B28)", "boot images not protected")
k = text("usr/lib/choutes/kernel")
need("KERNEL=linux-choutes" in k and "remove_others" in k and "Other kernels are not added" in k,
     "ChoutesOS Update: one kernel, linux-choutes; earlier kernels go after it is complete (B70)", "kernel helper not changed")
ik = text("usr/lib/choutes/calamares/install-kernel.sh")
need("kernel=linux-choutes" in ik and "first=choutesos" not in ik,
     "Setup: linux-choutes from the medium, nothing else kept (B68, B69)", "Setup: kernel step not changed")
need("vmlinuz-linux-choutes" in text("etc/calamares/modules/shellprocess-kernel.conf")
     and "GRUB_TOP_LEVEL: /boot/vmlinuz-linux-choutes" in text("etc/calamares/modules/grubcfg.conf"),
     "Setup: the boot menu starts linux-choutes", "Setup: boot menu kernel")
an = text("usr/lib/choutes/app-names")
need('"systemsettings", "kdesystemsettings", "org.kde.kinfocenter"' in an
     and '("choutesos-settings.desktop", "_launch", "Meta+I", "")' in text("usr/lib/choutes/shortcuts"),
     "one Settings: KDE System Settings not shown or found; Meta+I opens ChoutesOS Settings (B22)", "KDE System Settings still separate")
need(text("usr/lib/choutes/identity").count("ChoutesOS") >= 2 and "Exec = /usr/lib/choutes/identity" in text("usr/share/libalpm/hooks/choutes-os-release.hook"),
     "identity: ChoutesOS in the text console and lsb_release (B66)", "identity script missing")
UI = "usr/share/choutes/ui/js"
st = text(f"{UI}/settings.js")
need('def("performance"' in st and '"performance"' in st.split('catPage("system"', 1)[-1][:300],
     "Settings > System > Performance & effects (B57, B58, B72-B76)", "Performance page missing")
need('sub: "The ChoutesOS kernel"' in st and "ChoutesOS Modern" not in st, "Settings > Kernel: the one ChoutesOS kernel", "Settings > Kernel still offers two")
ppl = text("usr/lib/choutes/ui/cui/people.py")
need("def perf_auto_choice" in ppl and "maximizeEnabled" in ppl and 'startswith("choutes")' in ppl,
     "System Manager: Auto profile from the hardware; ChoutesOS parts never removed in Settings (B27)", "System Manager or removal guard missing")
need("--perf-login" in text("etc/xdg/autostart/choutesos-perf-login.desktop"), "effects profile applied at every login (B58)", "perf login missing")
sm = ROOT / "usr/bin/choutes-system-manager"
need(os.access(sm, os.X_OK) and (ROOT / "usr/lib/systemd/user/graphical-session.target.wants/choutes-system-manager.service").is_symlink()
     and "SYSTEM_MANAGER = \"/usr/bin/choutes-system-manager\"" in ppl,
     "System Manager (Rust): installed, its watcher starts with the desktop, Settings uses it (B71)", "System Manager missing")
if os.access(sm, os.X_OK):
    import json
    import subprocess
    try:
        d = json.loads(subprocess.run([str(sm), "detect"], capture_output=True, text=True, timeout=20).stdout)
        need(d.get("threads", 0) >= 1 and "memGB" in d, f"System Manager runs: {d.get('threads')} threads, {d.get('memGB')} GB on this computer",
             "System Manager does not answer")
    except (OSError, ValueError, subprocess.SubprocessError):
        need(False, "", "System Manager does not run")
need(os.access(ROOT / "usr/bin/choutesos-settings-next", os.X_OK) and "NoDisplay=true" in text("usr/share/applications/choutesos-settings-next.desktop"),
     "ChoutesOS Settings in Rust (rust-glass): installed as choutesos-settings-next", "the Rust Settings is missing")
sys.exit(1 if bad else 0)
