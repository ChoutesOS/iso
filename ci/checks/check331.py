#!/usr/bin/env python3
"""Pack 331: checks of the ported apps in the extracted packages (ROOT) and of the image list (PROFILE).
Usage: check331.py ROOT PROFILE"""
import re
import sys
from pathlib import Path

ROOT, PROFILE = Path(sys.argv[1]), Path(sys.argv[2])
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


def found(pattern):
    return sorted(ROOT.glob(pattern))


# Files (Dolphin with the Explorer of the ported apps)
need((ROOT / "usr/bin/dolphin").is_file() and "Name=Files" in text("usr/share/applications/org.kde.dolphin.desktop"),
     "Files: the program and its launcher (Name=Files)", "Files: program or launcher missing")
need(bool(found("usr/lib/libchoutesos-files-private.so*")), "Files: its library (choutesos-files-private)",
     "Files: libchoutesos-files-private is missing")
need(bool(found("usr/lib/libchoutesos-archive.so*")) and (ROOT / "usr/lib/pkgconfig/choutesos-archive.pc").is_file(),
     "archive engine: choutesos-archive (zip, 7z, tar, rar reading in Files)", "the archive engine is missing")
need(not (ROOT / "etc/skel/.local/share/kxmlgui5/dolphin/dolphinui.rc").exists(),
     "Files: its own toolbars (the old toolbar file is gone)", "the old toolbar file of Dolphin is still in the profile")
# The style and the window decoration
need(bool(found("usr/lib/qt6/plugins/org.kde.kdecoration3/org.choutesos.decoration.so")),
     "window decoration: org.choutesos.decoration", "the ChoutesOS window decoration is missing")
need(bool(found("usr/lib/qt6/plugins/styles/*choutesos*.so")), "widget style: ChoutesOS", "the ChoutesOS widget style is missing")
need((ROOT / "etc/xdg/choutesosrc").is_file(), "style settings: /etc/xdg/choutesosrc", "/etc/xdg/choutesosrc is missing")
need((ROOT / "usr/lib/qt6/qml/org/choutesos/ui/qmldir").is_file(), "QML module org.choutesos.ui (Task Manager)",
     "the QML module org.choutesos.ui is missing")
kw = text("etc/xdg/kwinrc")
need("library=org.choutesos.decoration" in kw and "theme=ChoutesOS" in kw and "kwin4_effect_shapecornersEnabled=false" in kw,
     "KWin: the ChoutesOS decoration (its own rounded corners)", "kwinrc is not set for the ChoutesOS decoration")
need("widgetStyle=ChoutesOS" in text("etc/xdg/kdeglobals"), "kdeglobals: widget style ChoutesOS",
     "kdeglobals has not the ChoutesOS widget style")
lnf = "usr/share/plasma/look-and-feel"
for t in ("org.choutes.desktop", "org.choutes.light.desktop"):
    d = text(f"{lnf}/{t}/contents/defaults")
    need("library=org.choutesos.decoration" in d and "widgetStyle=ChoutesOS" in d,
         f"global theme {t}: ChoutesOS decoration and style", f"global theme {t} has not the ChoutesOS decoration and style")
# Task Manager
need((ROOT / "usr/bin/choutesos-taskmanager").is_file(), "Task Manager: choutesos-taskmanager", "Task Manager is missing")
need("NoDisplay=true" in text("usr/share/applications/choutes-task-manager.desktop")
     and "Icon=choutesos-task-manager" in text("usr/share/applications/org.choutesos.taskmanager.desktop"),
     "Task Manager: one menu entry (the ChoutesOS launcher)", "Task Manager has two menu entries")
need("/usr/bin/choutesos-taskmanager" in text("usr/lib/choutes/apps/choutes-apps"),
     "Task Manager: the launcher opens the ported Task Manager", "the launcher does not open the ported Task Manager")
# The ChoutesOS app: safe start in virtual machines, Software downloads its lists
ui = text("usr/lib/choutes/ui/choutesos-ui")
need("def supervise" in ui and "--disable-gpu" in ui, "ChoutesOS app: starts again without the GPU after a crash (VMs)",
     "the ChoutesOS app has not the VM-safe start")
need("o.refresh_catalogs()" in text("usr/lib/choutes/ui/cui/update.py"), "Software: downloads the Flathub and FlatPark lists",
     "Software does not download its app lists")
# The licences of the ported apps are kept (GPL)
for p in ("choutesos-files", "choutesos-style", "choutesos-archive", "choutesos-taskmanager"):
    need(bool(found(f"usr/share/licenses/{p}/*")), f"{p}: licence kept", f"{p}: the licence is missing")
# No name of the source project in names or text (copyright lines and the authors' credits stay, as the GPL asks)
pat = re.compile(r"(?<![a-z])raye|raye(?![a-z])", re.I)   # not "grayed"
keep = re.compile(r"copyright|spdx|\(c\)|©|author|techoraye", re.I)
names = [str(p.relative_to(ROOT)) for p in ROOT.rglob("*") if pat.search(p.name)]
need(not names, "no old project name in file names", f"old project name in file names: {names[:8]}")
hits = []
binpat = re.compile(rb"(?<![A-Za-z])(?:[Rr]aye|RAYE)")


def clean_text(data, label):
    for line in data.decode("utf-8", "replace").splitlines():
        if pat.search(line) and not keep.search(line):
            hits.append(f"{label}: {line.strip()[:100]}")
            return


for p in ROOT.rglob("*"):
    if not p.is_file() or p.is_symlink() or "usr/share/licenses" in str(p):
        continue
    label = str(p.relative_to(ROOT))
    data = p.read_bytes()
    if data[:2] == b"\x1f\x8b":   # gzip (svgz, gz): its text is checked
        import gzip
        try:
            clean_text(gzip.decompress(data), label)
        except (OSError, EOFError):
            pass
        continue
    if b"\0" in data[:4096]:
        # a program: every match is checked with the text around it (the QML of a program carries its source lines,
        # with the copyright lines that the GPL keeps)
        for m in binpat.finditer(data):
            start = max(data.rfind(b"\n", 0, m.start()), data.rfind(b"\0", 0, m.start())) + 1
            ends = [e for e in (data.find(b"\n", m.end()), data.find(b"\0", m.end())) if e != -1]
            line = data[start:min(ends) if ends else len(data)].decode("utf-8", "replace")
            if not keep.search(line):
                hits.append(f"{label} (program): {line.strip()[:100]}")
                break
        continue
    clean_text(data, label)
need(not hits, "no old project name in the files", f"old project name in {len(hits)} files: {hits[:10]}")
# The image: Files instead of Dolphin
apps = (PROFILE / "applications.yaml").read_text(encoding="utf-8")
need("package: choutesos-files" in apps and "package: dolphin," not in apps and "\n      - dolphin\n" not in apps,
     "image: Files instead of Dolphin", "the image still lists Dolphin")
need(all(f"\n      - {p}\n" in apps for p in ("choutesos-style", "choutesos-archive", "choutesos-taskmanager")),
     "image: style, archive engine and Task Manager", "the image misses a ported app")
sys.exit(1 if bad else 0)
