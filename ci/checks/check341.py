"""ChoutesOS 27 checks of B54 (one motion system), B55 (one Liquid Glass design system), B56 (it covers every
first-party app), B76 (the glass falls back with the System Manager), and the old name inside binaries (check327
reads only text files).
   check341.py ROOT PACKAGE-SOURCES      ROOT: every package unpacked; PACKAGE-SOURCES: packages/ of ChoutesOS/packages"""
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


# ---- Plasma: glass and motion of the desktop -----------------------------------------------------------------------
kwin = text("etc/xdg/kwinrc")
for key in ("blurEnabled", "contrastEnabled", "scaleEnabled", "magiclampEnabled", "slidingpopupsEnabled"):
    need(f"{key}=true" in kwin, f"B54/B55: KWin {key}", f"B54/B55: KWin {key} is not on in /etc/xdg/kwinrc")
need(not re.search(r"^AnimationDurationFactor=0\s*$", text("etc/xdg/kdeglobals"), re.M),
     "B54: animations are on by default (the System Manager lowers them)", "B54: animations are off for everyone")
need((ROOT / "usr/bin/choutes-system-manager").is_file(), "B76: the System Manager is there for the fallback",
     "B76: usr/bin/choutes-system-manager is missing")

# ---- Rust apps: one design system, used by every app ---------------------------------------------------------------
need(bool(text("usr/share/doc/choutesos-desktop/DESIGN.md")), "B55: the design system is documented (DESIGN.md)",
     "B55: usr/share/doc/choutesos-desktop/DESIGN.md is missing")
for pkg in ("choutesos-desktop", "choutesos-installer-next"):
    tars = sorted((SRC / pkg).glob("*.tar.gz"))
    need(len(tars) == 1, f"{pkg}: one source tarball", f"{pkg}: {len(tars)} source tarballs")
    if len(tars) != 1:
        continue
    with tarfile.open(tars[0]) as t:
        files = {m.name.split("/", 1)[1]: m for m in t.getmembers() if m.isfile() and "/" in m.name}
        read = lambda n: t.extractfile(files[n]).read().decode("utf-8", "replace")
        apps = sorted(n for n in files if re.fullmatch(r"(apps/[^/]+|app)/src/main\.rs", n))
        need(bool(apps), f"{pkg}: apps found", f"{pkg}: no app in the tarball")
        lazy = [a for a in apps if "apply_look(" not in read(a)]
        need(not lazy, f"B56: every app of {pkg} uses the ChoutesOS look ({len(apps)})",
             f"B56: apps of {pkg} without choutes_ui::apply_look: {lazy}")
        ui = read("crates/choutes-ui/src/lib.rs") if "crates/choutes-ui/src/lib.rs" in files else ""
        need("reduce_transparency = " in ui and "reduce_motion = " in ui,
             f"B76: the look of {pkg} follows Reduce Motion and the blur fallback",
             f"B76: choutes-ui of {pkg} ignores Reduce Motion or the blur fallback")

# ---- the old name inside binaries (compiled QML resources, programs) -------------------------------------------------
# shortcut: compressed resources (zlib in rcc) are not unpacked, so a name inside them is missed; unpack rcc when a
# compressed QML resource of ours appears.
OLD = ("Choutes" + " Project").encode()
left = []
for p in ROOT.rglob("*"):
    if p.is_symlink() or not p.is_file() or "keyrings" in p.parts:
        continue
    try:
        if p.stat().st_size > 64_000_000:
            continue
        data = p.read_bytes()
    except OSError:
        continue
    if b"\0" in data[:4096] and OLD in data:
        left.append(str(p.relative_to(ROOT)))
need(not left, '"Choutes Project" in no binary', f'"Choutes Project" in binaries: {left[:6]}')

# Owner, 19 Dec 2026: no Flatpak runtimes on the medium; Gwenview, Haruna and KCalc are native.
apps = (Path(__file__).resolve().parents[2] / "profile/applications.yaml").read_text()
need("  applications: []" in apps and all(f"\n      - {a}\n" in apps for a in ("gwenview", "haruna", "kcalc")),
     "size: no bundled Flatpaks; Gwenview, Haruna, KCalc are native packages",
     "size: the image still bundles Flatpaks or misses the native apps")
need(not re.search(r"^\s+- (wine|wine-mono|wine-gecko|winetricks)\s*$", apps, re.M),
     "size: Wine is installed on demand, not on the medium", "size: Wine is still on the medium")
build = (Path(__file__).resolve().parents[1] / "build-all.sh").read_text()
need("kernels/*nvidia-580xx*" in build, "size: only the NVIDIA 620 driver on the medium",
     "size: the NVIDIA 580 driver is still copied to the medium")

print(f"check341: {fails} failed")
sys.exit(1 if fails else 0)
