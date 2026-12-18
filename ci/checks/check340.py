"""ChoutesOS 27 checks of B65/VBUG-07 (package names), B05 (Files starts: the start itself is step 5b of
ci/build-all.sh) and B26/B48 (ChoutesOS icons), on the unpacked packages.
   check340.py ROOT PROFILE PACKAGE-SOURCES      ROOT: every package unpacked; PROFILE: profile/ of the image;
                                                PACKAGE-SOURCES: packages/ of ChoutesOS/packages"""
import re
import subprocess
import sys
from pathlib import Path

ROOT, PROFILE, SRC = (Path(a) for a in sys.argv[1:4])
fails = 0

# Old package name -> new package name (docs/naming/rename-map.csv of ChoutesOS/packages).
RENAMED = {
    "choutes-app-base": "app-base", "choutes-store": "software", "choutes-driver-manager": "drivers",
    "choutes-cleaner": "cleaner", "choutes-welcome": "welcome", "choutes-branding": "branding",
    "choutes-calamares-config": "installer-config", "choutes-first-start": "first-start", "choutes-kcmhost": "kcmhost",
    "choutes-keyring": "choutesos-keyring", "choutes-plasma-theme": "theme", "choutes-polkit-agent": "polkit-agent",
    "choutes-printing-off": "printing-off", "choutes-printing": "printing", "choutes-release": "choutesos-release",
    "choutes-rounded-corners": "rounded-corners", "choutes-settings": "settings", "choutes-system-manager": "system-manager",
    "choutes-wallpapers": "wallpapers", "choutesos-archive": "archive", "choutesos-files": "files", "choutesos-icons": "icons",
    "choutesos-look": "look", "choutesos-style": "style", "choutesos-taskmanager": "task-manager", "choutesos-ui": "ui",
}


def need(ok, good, bad):
    global fails
    print(("ok    " if ok else "FAIL  ") + (good if ok else bad))
    fails += not ok


def text(rel):
    p = ROOT / rel
    return p.read_text(errors="replace") if p.is_file() else ""


def meta(pkgbuild):
    """pkgname and, per package, replaces/conflicts/provides (split packages: inside package_NAME)."""
    script = r'''source "$1" >/dev/null 2>&1
for n in "${pkgname[@]}"; do
  ( r=("${replaces[@]}"); c=("${conflicts[@]}"); p=("${provides[@]}")
    if declare -F "package_$n" >/dev/null; then
      eval "$(declare -f "package_$n" | grep -E '^\s*(replaces|conflicts|provides)=' | sed 's/^\s*//')"
      r=("${replaces[@]}"); c=("${conflicts[@]}"); p=("${provides[@]}")
    fi
    printf '%s|%s|%s|%s\n' "$n" "${r[*]}" "${c[*]}" "${p[*]}" )
done'''
    out = subprocess.run(["bash", "-c", script, "_", str(pkgbuild)], capture_output=True, text=True).stdout
    return [line.split("|") for line in out.splitlines() if line.count("|") == 3]


# ---- B65 / VBUG-07: the packages have their new names, with a safe pacman migration ----------------------------
pkgs = {}
for f in sorted(SRC.glob("*/PKGBUILD")):
    for name, rep, con, prov in meta(f):
        pkgs[name] = (rep.split(), con.split(), [p.split("=")[0] for p in prov.split()])
old_left = sorted(set(pkgs) & set(RENAMED))
need(not old_left, "B65: no package keeps an old name", f"B65: old package names still built: {old_left}")
bad = [f"{new} ({old})" for old, new in RENAMED.items() if new in pkgs
       and not (old in pkgs[new][0] and old in pkgs[new][1] and old in pkgs[new][2])]
need(not bad and all(n in pkgs for n in RENAMED.values()),
     f"B65: {len(RENAMED)} packages replace, conflict with and provide their old names (pacman upgrade)",
     f"B65: migration missing for {bad or sorted(set(RENAMED.values()) - set(pkgs))}")
apps = (PROFILE / "applications.yaml").read_text()
listed = sorted(o for o in RENAMED if re.search(rf"(^\s+- {re.escape(o)}\s*$|package: {re.escape(o)}\b)", apps, re.M))
need(not listed, "B65: the image lists the new package names", f"B65: the image still lists {listed}")
hooks = [h for h in ROOT.glob("usr/share/libalpm/hooks/*.hook")
         if any(f"Target = {o}" == l.strip() for o in RENAMED for l in h.read_text(errors="replace").splitlines())]
need(not hooks, "B65: pacman hooks follow the new package names",
     f"B65: hooks with an old package name: {[h.name for h in hooks]}")
syspk = set(text("usr/share/choutes/system-packages").split())
need({"app-base", "software", "drivers", "cleaner", "welcome", "branding", "installer-config", "choutesos-keyring",
      "choutesos-release"} <= syspk, "B65: the system package list (protected in Software) has the new names",
     "B65: the system package list misses new names")
prog = text("usr/lib/choutes/apps/choutes-apps")
need('RELEASE_PACKAGE = "choutesos-release"' in prog and '"app-base", "software", "drivers", "cleaner"' in prog
     and '["pacman", "-Q", "app-base"]' in prog,
     "B65: the apps ask pacman for the new package names", "B65: the apps still ask pacman for old package names")

# VBUG-07: the Library of Software shows apps only (never ChoutesOS's own packages), and no system updates
upd = text("usr/lib/choutes/ui/cui/update.py")
need("o.is_system_package(v.get(\"id\", \"\"))" in upd and 'v.get("source") == "choutes"' in upd,
     "VBUG-07: the Library hides the packages of ChoutesOS whatever their names",
     "VBUG-07: the Library would show ChoutesOS packages by their package names")
sw = text("usr/share/choutes/ui/js/software.js")
lib = sw[sw.find("async function swLibrary"):sw.find("async function swSettings")]
need(lib and not re.search(r"ChoutesOS Update|kernel|driver|operating system", lib, re.I),
     "VBUG-07: the Library explains app updates only (system updates stay in Settings)",
     "VBUG-07: the Library talks about system updates")

# ---- B05: Files has a working launcher (the start itself: step 5b of ci/build-all.sh) --------------------------
desk = text("usr/share/applications/org.kde.dolphin.desktop")
need((ROOT / "usr/bin/dolphin").is_file() and re.search(r"^Exec=dolphin\b", desk, re.M) is not None,
     "B05: Files has its program and menu entry (org.kde.dolphin.desktop, Exec=dolphin)",
     "B05: Files has no program or no menu entry that starts it")
pins = text("usr/share/choutes/taskbar.js") + "".join(
    p.read_text(errors="replace") for p in ROOT.glob("usr/share/plasma/look-and-feel/*/contents/layouts/*-layout.js"))
need("org.kde.dolphin.desktop" in pins or "org\\.kde\\.dolphin" in pins,
     "B05: the taskbar pin of Files names its menu entry", "B05: the taskbar pin of Files names a missing entry")

# ---- B26/B48: ChoutesOS icons, not the generic KDE ones -----------------------------------------------------
icons = {p.stem for p in ROOT.glob("usr/share/icons/**/*") if p.suffix in (".svg", ".png", ".svgz")} | \
        {p.stem for p in ROOT.glob("usr/share/pixmaps/*")}
missing = []
for d in ROOT.glob("usr/share/applications/*.desktop"):
    t = d.read_text(errors="replace")
    if "Type=Application" not in t or re.search(r"^(NoDisplay|Hidden)=true", t, re.M):
        continue
    m = re.search(r"^Icon=(.+)$", t, re.M)
    icon = m.group(1).strip() if m else ""
    if not icon or not (icon in icons or (icon.startswith("/") and (ROOT / icon.lstrip("/")).is_file())):
        missing.append(f"{d.name}:{icon or '-'}")
need(not missing, "B48: every ChoutesOS app in the menu has a ChoutesOS icon",
     f"B48: apps without their own icon: {missing}")
names = text("usr/lib/choutes/app-names")
named = re.findall(r'": \("[^"]+", "[^"]+", "([\w.-]+)"\)', names)
need(named and all(n in icons for n in named), f"B48: {len(named)} KDE apps get ChoutesOS icons (Files, Terminal, ...)",
     f"B48: icons of renamed KDE apps missing: {[n for n in named if n not in icons]}")
chain = [text(f"usr/share/icons/{t}/index.theme") for t in ("Choutes", "Choutes-Light")]
need(all(re.search(r"^Inherits=ChoutesOS-Icons", c, re.M) for c in chain) and
     (ROOT / "usr/share/icons/ChoutesOS-Icons/index.theme").is_file(),
     "B26: the icon themes start with the ChoutesOS icons (Breeze only as the last fallback)",
     "B26: the icon themes do not start with the ChoutesOS icons")

# Folders, files, drives and the everyday apps take their icon from the ChoutesOS icons, not from Breeze.
theme = ROOT / "usr/share/icons/ChoutesOS-Icons"
dirs = re.search(r"^Directories=(.*)$", (theme / "index.theme").read_text(errors="replace") if theme.is_dir() else "", re.M)
dirs = dirs.group(1).split(",") if dirs else []
CORE = ("folder", "user-home", "user-desktop", "folder-download", "folder-documents", "folder-pictures", "folder-music",
        "folder-videos", "user-trash", "text-x-generic", "image-x-generic", "audio-x-generic", "video-x-generic",
        "application-pdf", "application-x-ms-dos-executable", "package-x-generic", "drive-harddisk",
        "drive-removable-media", "media-optical", "computer", "network-wireless", "printer", "input-gaming",
        "org.kde.ark", "org.kde.spectacle", "org.kde.konsole", "org.kde.kate", "htop", "gvim", "winetricks", "wine",
        "gparted", "system-software-install", "system-software-update")
gone = [n for n in CORE if not any((theme / d / f"{n}{x}").exists() for d in dirs for x in (".svg", ".png"))]
need(dirs and not gone, f"B48: {len(CORE)} folder, file, drive and app icons come from the ChoutesOS icons",
     f"B48: these icons fall back to Breeze: {gone}")
hidden = text("usr/lib/choutes/app-names")
need(all(f'"{a}"' in hidden for a in ("bssh", "bvnc", "avahi-discover")),
     "B26: tools with only a generic icon (avahi browsers, ...) are not shown in the menu",
     "B26: the avahi browsers would show in the menu with a generic icon")

print(f"\ncheck340: {fails} failed")
sys.exit(1 if fails else 0)
