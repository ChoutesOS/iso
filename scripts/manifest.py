#!/usr/bin/env python3
"""Read profile/applications.yaml, the single Choutes Project application manifest.

Usage: manifest.py MANIFEST COMMAND
  packages   native package list for archiso (packages.x86_64)
  aur        AUR builds, one per line: base version package...
  remotes    Flatpak remotes, one per line: name url
  flatpaks   Flatpak applications, one per line: id branch remote-or-flatpakref
  extensions Flatpak extensions, one per line: id branch remote
  languages  Flatpak languages, separated by ';'
  json       installer verification data (JSON)
"""
import json
import os
import sys

import yaml


def load(path):
    with open(path, encoding="utf-8") as f:
        data = yaml.safe_load(f)
    if data.get("version") != 1:
        sys.exit("unsupported manifest version")
    # An empty list in the file (a key with only a comment under it) is read as an empty list.
    fp = data.get("flatpak") or {}
    for key in ("remotes", "applications", "extensions", "languages"):
        if fp.get(key) is None:
            fp[key] = []
    data["flatpak"] = fp
    native = data.get("native") or {}
    for key in ("applications", "aur"):
        if native.get(key) is None:
            native[key] = []
    if native.get("groups") is None:
        native["groups"] = {}
    native["groups"] = {g: (names or []) for g, names in native["groups"].items()}
    data["native"] = native
    return data


def packages(data):
    seen, out = set(), []
    for group, names in data["native"]["groups"].items():
        out.append(f"# {group}")
        for name in names:
            if name in seen:
                sys.exit(f"package listed twice: {name}")
            seen.add(name)
            out.append(name)
    for app in data["native"]["applications"]:
        if app["package"] not in seen:
            sys.exit(f"native application {app['name']} ({app['package']}) is not in any group")
    aur = {p for entry in data["native"]["aur"] for p in entry["packages"]}
    for app in data["native"]["applications"]:
        if app["source"] == "aur" and app["package"] not in aur:
            sys.exit(f"AUR application {app['package']} has no entry under native.aur")
    return "\n".join(out) + "\n"


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    data = load(sys.argv[1])
    cmd = sys.argv[2]
    fp = data["flatpak"]
    if cmd == "packages":
        sys.stdout.write(packages(data))
    elif cmd == "aur":
        for e in data["native"]["aur"]:
            print(e["base"], e["version"], *e["packages"])
    elif cmd == "remotes":
        for r in fp["remotes"]:
            print(r["name"], r["url"])
    elif cmd == "flatpaks":
        # CHOUTES_BUNDLED_ONLY=1: only the applications that are on the installation medium.
        only = os.environ.get("CHOUTES_BUNDLED_ONLY") == "1"
        for a in fp["applications"]:
            if only and not a.get("bundled"):
                continue
            print(a["id"], a["branch"], a.get("flatpakref") or a["remote"])
    elif cmd == "extensions":
        for e in fp["extensions"]:
            print(e["id"], e["branch"], e["remote"])
    elif cmd == "languages":
        print(";".join(fp["languages"]))
    elif cmd == "json":
        out = {
            "flatpak": [
                {"name": a["name"], "id": a["id"], "kind": "app", "mandatory": a["mandatory"],
                 "bundled": bool(a.get("bundled"))}
                for a in fp["applications"]
            ] + [
                {"name": e["name"], "id": e["id"], "kind": "runtime", "mandatory": e["mandatory"]}
                for e in fp["extensions"]
            ],
            "native": [
                {"name": a["name"], "package": a["package"], "mandatory": a["mandatory"]}
                for a in data["native"]["applications"]
            ],
        }
        json.dump(out, sys.stdout, indent=2)
        sys.stdout.write("\n")
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
