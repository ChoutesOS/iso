#!/usr/bin/env python3
"""Pack 335: Software reads an AppStream list with the backend of this build (a small sample list in a temporary
folder; nothing is installed) and shows its apps on Home, in a category, in search and on the app page.
Usage: check335.py ROOT"""
import json
import os
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1])
tmp = Path(tempfile.mkdtemp(prefix="choutes-store-check-"))
os.environ["HOME"] = str(tmp)
os.environ["XDG_CACHE_HOME"] = str(tmp / "cache")
os.environ["XDG_CONFIG_HOME"] = str(tmp / "config")
os.environ["XDG_DATA_HOME"] = str(tmp / "data")
os.environ["CHOUTES_UI_TEST"] = "1"
(tmp / "as.xml").write_text("""<?xml version="1.0"?>
<components version="0.14" origin="flathub">
<component type="desktop-application"><id>org.kde.kate</id><name>Kate</name><summary>Text editor</summary>
<categories><category>Utility</category><category>TextEditor</category></categories>
<description><p>An editor.</p><ul><li>Tabs</li><li>Plugins</li></ul></description>
<screenshots><screenshot type="default"><image type="source">https://example.invalid/a.png</image></screenshot></screenshots>
<bundle type="flatpak">app/org.kde.kate/x86_64/stable</bundle></component>
<component type="desktop-application"><id>net.supertuxkart.SuperTuxKart</id><name>SuperTuxKart</name><summary>Kart racing</summary>
<categories><category>Game</category><category>ArcadeGame</category></categories><description><p>Race.</p></description>
<bundle type="flatpak">app/net.supertuxkart.SuperTuxKart/x86_64/stable</bundle></component>
<component type="desktop-application"><id>org.gimp.GIMP</id><name>GIMP</name><summary>Image editor</summary>
<categories><category>Graphics</category></categories><description><p>Draw.</p></description>
<bundle type="flatpak">app/org.gimp.GIMP/x86_64/stable</bundle></component>
</components>""")
sys.path.insert(0, str(ROOT / "usr/lib/choutes/ui"))
import cui.base as b  # noqa: E402
b.OLD_BACKEND = str(ROOT / "usr/lib/choutes/apps/choutes-apps")
from cui import devices, people, system, update  # noqa: E402,F401
o = update.old()
o.catalog_files = lambda: [(tmp / "as.xml", "flathub", tmp / "icons")]
bad = 0


def need(ok, good, fail):
    global bad
    print(("ok    " if ok else "FAIL  ") + (good if ok else fail))
    bad += 0 if ok else 1


try:
    cat = o.load_catalog()
except Exception as e:
    cat = []
    need(False, "", f"Software: the app list cannot be read ({type(e).__name__}: {e})")
need(len(cat) == 3, "Software: an AppStream list is read (3 of 3 sample apps)", f"Software: {len(cat)} of 3 sample apps read")
M = b.METHODS
for call, test, what in (
        (("store.home",), lambda r: sum(len(x["apps"]) for x in r["rows"]) > 0, "Home shows apps"),
        (("store.home", "games"), lambda r: "net.supertuxkart.SuperTuxKart" in json.dumps(r["rows"]), "Games shows the game"),
        (("store.category", "create"), lambda r: "org.gimp.GIMP" in json.dumps(r["apps"]), "a category shows its apps"),
        (("store.search", "kate"), lambda r: "org.kde.kate" in json.dumps(r), "search finds an app"),
        (("store.app", "flathub:org.kde.kate"), lambda r: r.get("name") == "Kate", "the app page opens")):
    try:
        r = M[call[0]](*call[1:])
        json.dumps(r)
        need(test(r), f"Software: {what}", f"Software: {what} (no): {str(r)[:160]}")
    except Exception as e:
        need(False, "", f"Software: {what}: {type(e).__name__}: {e}")
sys.exit(1 if bad else 0)
