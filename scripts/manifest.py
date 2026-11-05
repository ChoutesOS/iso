#!/usr/bin/env python3
"""Read profile/applications.yaml, the single ChoutesOS application manifest.

Usage: manifest.py MANIFEST COMMAND
  packages   native package list for archiso (packages.x86_64)
  aur        AUR builds, one per line: base version deps|nodeps package...
  drivers    driver sets on the installation medium, one per line: name package...
  remotes    Flatpak remotes, one per line: name url
  flatpaks   Flatpak applications, one per line: id branch remote-or-flatpakref
  extensions Flatpak extensions, one per line: id branch remote
  languages  Flatpak languages, separated by ';'
  json       installer verification data (JSON)
"""
import json
import sys

import yaml


def load(path):
    with open(path, encoding="utf-8") as f:
        data = yaml.safe_load(f)
    if data.get("version") != 1:
        sys.exit("unsupported manifest version")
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
    # Driver sets conflict with each other and are installed by the installer only.
    for driver in data.get("drivers", []):
        for name in driver["packages"]:
            if name in seen:
                sys.exit(f"driver package {name} ({driver['name']}) must not be in a package group")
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
            # nodeps: binary packages whose build needs none of their dependencies,
            # for example NVIDIA drivers that depend on each other.
            print(e["base"], e["version"], "nodeps" if e.get("nodeps") else "deps", *e["packages"])
    elif cmd == "drivers":
        for d in data.get("drivers", []):
            print(d["name"], *d["packages"])
    elif cmd == "remotes":
        for r in fp["remotes"]:
            print(r["name"], r["url"])
    elif cmd == "flatpaks":
        for a in fp["applications"]:
            print(a["id"], a["branch"], a.get("flatpakref") or a["remote"])
    elif cmd == "extensions":
        for e in fp["extensions"]:
            print(e["id"], e["branch"], e["remote"])
    elif cmd == "languages":
        print(";".join(fp["languages"]))
    elif cmd == "json":
        out = {
            "flatpak": [
                {"name": a["name"], "id": a["id"], "kind": "app", "mandatory": a["mandatory"]}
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
