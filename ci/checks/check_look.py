#!/usr/bin/env python3
"""Pack 308: real checks of choutesos-look on the unpacked package (ROOT = the package files).
1. Every cursor file of both themes is read by libXcursor itself (the library KWin and X11 programs use):
   the number of images, every size 24/32/48/64/96, hotspots inside the image.
2. Every cursor name of the freedesktop/CSS list that Plasma and programs ask for exists.
3. The window frame: every element id that Aurorae reads exists in decoration.svg and in each button.
4. The colour schemes have every group KDE reads.
check_look.py ROOT"""
import configparser
import ctypes
import ctypes.util
import os
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(sys.argv[1])
bad = []


class XcursorImage(ctypes.Structure):
    _fields_ = [("version", ctypes.c_uint), ("size", ctypes.c_uint), ("width", ctypes.c_uint), ("height", ctypes.c_uint),
                ("xhot", ctypes.c_uint), ("yhot", ctypes.c_uint), ("delay", ctypes.c_uint), ("pixels", ctypes.c_void_p)]


class XcursorImages(ctypes.Structure):
    _fields_ = [("nimage", ctypes.c_int), ("images", ctypes.POINTER(ctypes.POINTER(XcursorImage))), ("name", ctypes.c_char_p)]


name = ctypes.util.find_library("Xcursor")
if not name:
    print("STOP libXcursor is not on this computer")
    sys.exit(2)
X = ctypes.CDLL(name)
X.XcursorFilenameLoadAllImages.restype = ctypes.POINTER(XcursorImages)
X.XcursorFilenameLoadAllImages.argtypes = [ctypes.c_char_p]
X.XcursorImagesDestroy.argtypes = [ctypes.POINTER(XcursorImages)]

NEEDED = ["default", "left_ptr", "text", "xterm", "pointer", "hand2", "help", "progress", "wait", "watch", "crosshair", "move",
          "all-scroll", "not-allowed", "no-drop", "grab", "grabbing", "copy", "alias", "context-menu", "cell", "vertical-text",
          "col-resize", "row-resize", "n-resize", "e-resize", "s-resize", "w-resize", "ne-resize", "nw-resize", "se-resize",
          "sw-resize", "ns-resize", "ew-resize", "nesw-resize", "nwse-resize", "zoom-in", "zoom-out", "size_all", "size_ver",
          "size_hor", "size_bdiag", "size_fdiag", "split_h", "split_v", "openhand", "closedhand", "forbidden", "dnd-move",
          "dnd-copy", "dnd-link", "dnd-no-drop", "top_left_corner", "bottom_right_corner", "pencil"]
for theme in ("ChoutesOS", "ChoutesOS-Light"):
    d = ROOT / "usr/share/icons" / theme / "cursors"
    files = sorted(p for p in d.iterdir() if not p.is_symlink())
    links = sorted(p for p in d.iterdir() if p.is_symlink())
    for p in links:
        if not p.resolve().exists():
            bad.append(f"{theme}: broken link {p.name}")
    total = 0
    for p in files:
        imgs = X.XcursorFilenameLoadAllImages(str(p).encode())
        if not imgs:
            bad.append(f"{theme}/{p.name}: libXcursor cannot read it")
            continue
        n = imgs.contents.nimage
        sizes = {}
        for i in range(n):
            im = imgs.contents.images[i].contents
            sizes[im.size] = sizes.get(im.size, 0) + 1
            if im.width != im.size or im.height != im.size or im.xhot >= im.width or im.yhot >= im.height or not im.pixels:
                bad.append(f"{theme}/{p.name}: image {i} wrong ({im.width}x{im.height}, hotspot {im.xhot},{im.yhot})")
        frames = set(sizes.values())
        if sorted(sizes) != [24, 32, 48, 64, 96] or len(frames) != 1:
            bad.append(f"{theme}/{p.name}: sizes {sizes}")
        total += n
        X.XcursorImagesDestroy(imgs)
    for need in NEEDED:
        if not (d / need).exists():
            bad.append(f"{theme}: no cursor named {need}")
    idx = configparser.ConfigParser()
    idx.read(ROOT / "usr/share/icons" / theme / "index.theme")
    if not idx.has_option("Icon Theme", "Name"):
        bad.append(f"{theme}: index.theme without a name")
    print(f"ok    {theme}: {len(files)} cursor files read by libXcursor ({total} images), {len(links)} other names, all needed names present"
          if not [b for b in bad if b.startswith(theme)] else f"FAIL  {theme}")

FRAME = ["topleft", "top", "topright", "left", "center", "right", "bottomleft", "bottom", "bottomright"]
STATES = ["active-center", "hover-center", "pressed-center", "inactive-center", "deactivated-center"]
for theme in ("ChoutesOS", "ChoutesOS-Light"):
    d = ROOT / "usr/share/aurorae/themes" / theme
    ids = {e.get("id") for e in ET.parse(d / "decoration.svg").iter() if e.get("id")}
    for pref in ("decoration", "decoration-inactive"):
        for k in FRAME:
            if f"{pref}-{k}" not in ids:
                bad.append(f"{theme}: decoration.svg has no {pref}-{k}")
    for b in ("close", "maximize", "restore", "minimize", "alldesktops", "keepabove", "keepbelow", "shade", "help"):
        ids = {e.get("id") for e in ET.parse(d / f"{b}.svg").iter() if e.get("id")}
        for s in STATES:
            if s not in ids:
                bad.append(f"{theme}: {b}.svg has no {s}")
    rc = configparser.ConfigParser()
    rc.read(d / f"{theme}rc")
    for sec, key in (("General", "ActiveTextColor"), ("Layout", "TitleHeight"), ("Layout", "ButtonWidth")):
        if not rc.has_option(sec, key):
            bad.append(f"{theme}rc: no {sec}/{key}")
    print(f"ok    window frame {theme}: every element Aurorae reads is there" if not [b for b in bad if theme in b and "svg" in b] else f"FAIL  window frame {theme}")

for cs in ("ChoutesOSDark", "ChoutesOSLight"):
    c = configparser.ConfigParser(strict=False, interpolation=None)
    c.optionxform = str
    c.read(ROOT / f"usr/share/color-schemes/{cs}.colors")
    for g in ("Colors:Window", "Colors:View", "Colors:Button", "Colors:Selection", "Colors:Tooltip", "Colors:Complementary", "Colors:Header", "WM"):
        if not c.has_section(g):
            bad.append(f"{cs}: no [{g}]")
    print(f"ok    colour scheme {cs}" if not [b for b in bad if b.startswith(cs)] else f"FAIL  colour scheme {cs}")

for b in bad:
    print("      " + b)
sys.exit(1 if bad else 0)
