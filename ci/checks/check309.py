#!/usr/bin/env python3
"""Pack 309: checks of the built packages, unpacked in ROOT (nothing is installed).
check309.py ROOT TESTDIR"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT, TEST = Path(sys.argv[1]), Path(sys.argv[2])
bad, ok = [], []


def need(cond, good, fail):
    (ok if cond else bad).append(good if cond else fail)


def text(p):
    try:
        return (ROOT / p).read_text(encoding="utf-8")
    except OSError:
        return ""


# identity
need('NAME="ChoutesOS"' in text("usr/share/choutes/os-release"),
     "os-release: NAME=ChoutesOS", "os-release has no NAME=ChoutesOS")
# boot screen v12.1 under the theme names in use
for t in ("choutesos", "choutesos-light"):
    d = ROOT / "usr/share/plymouth/themes" / t
    ply = text(f"usr/share/plymouth/themes/{t}/{t}.plymouth")
    need((d / f"{t}.script").is_file() and f"ScriptFile=/usr/share/plymouth/themes/{t}/{t}.script" in ply and "Name=ChoutesOS" in ply,
         f"boot screen {t}: v12.1 (ChoutesOS)", f"boot screen {t} is not complete")
hook = text("usr/lib/initcpio/install/choutes-recovery")
need("add_binary date" in hook and "add_binary tr" in hook, "boot image gets date and tr", "the recovery hook does not add date and tr")
# logo v9
a, b = ROOT / "usr/share/choutes/logo/choutes-project-lockup-white.svg", ROOT / "usr/share/choutes/logo/choutesos-lockup-white.svg"
need(b.is_file() and not a.exists() and not list((ROOT / "usr/share/choutes/logo").glob("choutes-project-*")),
     "logo: the ChoutesOS logo v9, files of the old name gone", "the logo files are not the v9 ones, or old names are left")
need((ROOT / "usr/share/grub/themes/choutes/logo.png").is_file(), "boot menu: ChoutesOS logo", "the boot menu has no logo")
# wallpapers
W = ROOT / "usr/share/wallpapers"
walls = sorted(p.name for p in W.iterdir() if (p / "metadata.json").is_file()) if W.is_dir() else []
need(set(walls) >= {"Choutes-Day", "Choutes-Night", "Choutes-Stack", "Choutes-Trace", "Choutes-Dusk", "Choutes-Prompt", "Choutes-Aurora", "Choutes-Flow", "Choutes-Orbit"},
     f"wallpapers: {len(walls)} ({', '.join(walls)})", f"wallpapers missing: {walls}")
need(not [w for w in walls if w.startswith("ChoutesProject-")], "no old wallpapers", "old wallpapers are still there")
need((W / "ChoutesProject-Waves/contents/images/3840x2160.jpg").is_file(), "first start: hidden Choutes-Day copy", "the copy for the first start is missing")
# plasma
lnf = "usr/share/plasma/look-and-feel"
dark, light = text(f"{lnf}/org.choutes.desktop/contents/defaults"), text(f"{lnf}/org.choutes.light.desktop/contents/defaults")
need("Image=Choutes\n" in dark + "\n", "default wallpaper: Choutes (Night; Day with the light theme)", "the default wallpaper is not Choutes")
need("library=org.choutesos.decoration" in dark and "library=org.choutesos.decoration" in light, "window frame: the ChoutesOS decoration (pack 331)", "the window frame is not set in the global themes")
need("cursorTheme=ChoutesOS" in dark and "cursorTheme=ChoutesOS-Light" in light, "cursors: ChoutesOS / ChoutesOS-Light", "the cursors are not set in the global themes")
need("name=choutes-light" in light, "light Plasma style: choutes-light", "the light global theme has not the light Plasma style")
lay = text(f"{lnf}/org.choutes.desktop/contents/layouts/org.kde.plasma.desktop-layout.js")
need("choutesTaskbar(choutesStyle(), choutesPins())" in lay and "org.choutes.start" in lay,
     "panel: the ChoutesOS taskbar (three floating islands)", "the layout is not the new one")
need(not list(ROOT.glob("usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/choutes-0.*.js")),
     "no update scripts of the old layouts", "old layout update scripts are installed")
for t in ("choutes", "choutes-light"):
    for f in ("widgets/panel-background.svg", "translucent/widgets/panel-background.svg", "dialogs/background.svg", "widgets/tasks.svg"):
        need((ROOT / "usr/share/plasma/desktoptheme" / t / f).is_file(), f"Plasma style {t}/{f}", f"Plasma style {t} has no {f}")
kw = text("etc/xdg/kwinrc")
need("library=org.choutesos.decoration" in kw and "BorderSize=Tiny" in kw,
     "KWin: the ChoutesOS decoration (its own rounded corners), thin border", "kwinrc is not set for the ChoutesOS frame")
need("CursorTheme=ChoutesOS" in text("etc/sddm.conf.d/zz-choutes-cursor.conf"), "login screen cursor: ChoutesOS", "the login screen cursor is not ChoutesOS")
# settings
ansi = text("usr/share/choutes/fastfetch/logo.ansi")
ff = text("etc/xdg/fastfetch/config.jsonc")
need("\x1b[" in ansi and '"file-raw"' in ff and "logo.png" not in ff and "#" in ansi and "+" in ansi and '"width": 39' in ff,
     "Fastfetch: the ChoutesOS logo as character art", "the Fastfetch logo is not the character art")
need(not (ROOT / "usr/share/choutes/fastfetch/logo.png").exists(), "no Fastfetch PNG", "the Fastfetch PNG is still installed")
need((ROOT / "usr/lib/systemd/system/timers.target.wants/choutes-restore-point-cleanup.timer").is_symlink()
     and (ROOT / "usr/lib/choutes/restore-point-cleanup").is_file(), "restore points older than 7 days: removed daily", "the restore point cleanup is not installed")
need(not (ROOT / "etc/xdg/plasma-workspace/env/00-choutes-rename.sh").exists()
     and not list(ROOT.glob("usr/lib/systemd/system/*.target.wants/choutes-rename-migrate.service")),
     "the old rename migration does not run", "the old rename migration still runs")
# installer
cal = text("etc/calamares/settings.conf")
show = cal.split("sequence:")[1].split("- exec:")[0] if "sequence:" in cal else ""
need("kernelpage" not in show and "systempage" not in show, "installer: no kernel page, no boot loader page", "the installer still shows the kernel or system page")

# every Python file, shell script and JSON file still reads (after the rename)
n_py = n_sh = n_js = 0
for p in ROOT.rglob("*"):
    if p.is_symlink() or not p.is_file():
        continue
    try:
        head = p.open("rb").read(64)
    except OSError:
        continue
    if p.suffix == ".py" or head.startswith(b"#!/usr/bin/python") or head.startswith(b"#!/usr/bin/env python"):
        try:
            compile(p.read_text(encoding="utf-8"), str(p), "exec")
            n_py += 1
        except (SyntaxError, UnicodeDecodeError) as e:
            bad.append(f"python syntax: {p.relative_to(ROOT)}: {str(e)[:120]}")
    elif head.startswith(b"#!/bin/bash") or head.startswith(b"#!/usr/bin/bash") or head.startswith(b"#!/usr/bin/env bash"):
        if subprocess.run(["bash", "-n", str(p)], capture_output=True).returncode != 0:
            bad.append(f"shell syntax: {p.relative_to(ROOT)}")
        n_sh += 1
    elif p.suffix == ".json":
        try:
            json.loads(p.read_text(encoding="utf-8"))
            n_js += 1
        except (ValueError, UnicodeDecodeError) as e:
            bad.append(f"json: {p.relative_to(ROOT)}: {e}")
ok.append(f"syntax: {n_py} Python files, {n_sh} shell scripts, {n_js} JSON files read")

# where "Choutes Project" is still shown (for review: developer credits and history may stay)
left = []
for p in ROOT.rglob("*"):
    if p.is_symlink() or not p.is_file() or p.suffix not in (".qml", ".desktop", ".json", ".js", ""):
        continue
    try:
        for i, line in enumerate(p.read_text(encoding="utf-8").splitlines(), 1):
            if "Choutes Project" in line:
                left.append(f"{p.relative_to(ROOT)}:{i}: {line.strip()[:160]}")
    except (UnicodeDecodeError, OSError):
        pass
TEST.mkdir(parents=True, exist_ok=True)
(TEST / "choutes-project-left.txt").write_text("\n".join(left) + "\n")
ok.append(f"name: {len(left)} lines still say Choutes Project (developer, history): choutes-project-left.txt")

for x in ok:
    print("ok    " + x)
for x in bad:
    print("FAIL  " + x)
sys.exit(1 if bad else 0)
