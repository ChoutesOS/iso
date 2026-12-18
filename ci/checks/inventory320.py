#!/usr/bin/env python3
"""Pack 320 (directive §34.8, §37.3, §37.11): the package inventory of the private test image, machine-
readable and human-readable, compared with the approved manifest (packages.x86_64 made from
applications.yaml).
  inventory320.py PKGLIST MANIFEST_PACKAGES FLATPAK_LOCK OUTDIR
PKGLIST: the list mkarchiso writes of the live system (pkglist.x86_64.txt, "name version" per line)."""
import json
import sys
from pathlib import Path

pkglist, manifest, lock, out = (Path(x) for x in sys.argv[1:5])
installed = {}
for line in pkglist.read_text(encoding="utf-8").splitlines():
    parts = line.split()
    if len(parts) >= 2:
        installed[parts[0]] = parts[1]
groups, current = {}, "base"
for line in manifest.read_text(encoding="utf-8").splitlines():
    line = line.strip()
    if not line:
        continue
    if line.startswith("#"):
        current = line.lstrip("# ").strip() or current
        continue
    groups[line] = current
EXCLUDED = ("sober", "steam", "faugus-launcher", "bazaar", "mangohud", "gamemode", "vesktop", "discord",
            "firefox", "chromium", "brave-bin", "google-chrome")
flatpaks = []
if lock.is_file():
    for line in lock.read_text(encoding="utf-8").splitlines():
        if line.startswith("#") or "|" not in line:
            continue
        ref = line.split("|")[0].strip()
        if ref and ref.lower() != "ref":
            flatpaks.append(ref)           # applications and their runtimes
rows = []
for name, version in sorted(installed.items()):
    kind = f"manifest ({groups[name]})" if name in groups else "dependency"
    if name in EXCLUDED:
        kind = "EXCLUDED (directive §34.5)"
    rows.append({"package": name, "version": version, "class": kind})
missing = sorted(n for n in groups if n not in installed)
excluded = [r for r in rows if r["class"].startswith("EXCLUDED")]
data = {"packages": rows, "flatpak_apps": flatpaks, "manifest_missing": missing,
        "excluded_found": [r["package"] for r in excluded],
        "counts": {"installed": len(rows), "manifest": len(groups),
                   "dependencies": sum(1 for r in rows if r["class"] == "dependency")}}
out.mkdir(parents=True, exist_ok=True)
(out / "package-inventory.json").write_text(json.dumps(data, indent=1) + "\n", encoding="utf-8")
with open(out / "package-inventory.txt", "w", encoding="utf-8") as f:
    f.write("ChoutesOS private test image: packages of the live system (also copied to the installed system)\n")
    f.write(f"installed: {len(rows)}; from the manifest: {len(groups) - len(missing)} of {len(groups)}; "
            f"dependencies: {data['counts']['dependencies']}\n")
    f.write("manifest packages missing: " + (", ".join(missing) or "none") + "\n")
    f.write("excluded applications found: " + (", ".join(data["excluded_found"]) or "none") + "\n")
    f.write("Flatpak applications and runtimes on the medium: " + (", ".join(flatpaks) or "none") + "\n\n")
    for r in rows:
        f.write(f"{r['package']:<44} {r['version']:<28} {r['class']}\n")
print(f"ok    package inventory: {len(rows)} packages ({len(groups) - len(missing)} of {len(groups)} from the manifest, "
      f"{data['counts']['dependencies']} dependencies); excluded apps found: {len(excluded)}; manifest missing: {len(missing)}")
sys.exit(1 if excluded or missing else 0)
