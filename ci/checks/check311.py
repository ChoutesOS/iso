#!/usr/bin/env python3
"""Pack 311: checks of the built packages (unpacked in ROOT) for what pack 311 adds.
check311.py ROOT"""
import sys
from pathlib import Path

ROOT = Path(sys.argv[1])
ok, bad = [], []


def need(cond, good, fail):
    (ok if cond else bad).append(good if cond else fail)


def text(p):
    try:
        return (ROOT / p).read_text(encoding="utf-8")
    except OSError:
        return ""


apps = "usr/share/choutes/apps"
prog = text("usr/lib/choutes/apps/choutes-apps")
need("nvidia_options(dev[\"device\"], have)" in prog and "not supported by Choutes Project\"" not in prog,
     "Drivers: the NVIDIA driver of ChoutesOS is offered", "Drivers still says NVIDIA is not supported")
need("NVIDIA_TKG=" in text("usr/lib/choutes/driver-install"), "driver helper: the NVIDIA packages of ChoutesOS are allowed",
     "driver helper does not allow the NVIDIA packages")
page = text(f"{apps}/AndroidAppsPage.qml")
need(page.count("{") == page.count("}") and "\nWindow {" not in page and "backend.setupAndroid()" in page,
     "Android Apps: page (Settings and Software)", "Android Apps page missing")
need("waydroid init" in text("usr/lib/choutes/android") and "pacman -S --needed --noconfirm waydroid" in text("usr/lib/choutes/android"),
     "Android setup helper (Waydroid from the Arch repository)", "Android setup helper missing")
store = text(f"{apps}/Store.qml")
need('view: "android"' in store and 'view: "windows"' in store and "AndroidAppsPage.qml" in store,
     "Software: Windows apps and Android apps", "Software has no Windows/Android places")
sb = text("usr/lib/choutes/secureboot")
need("mokutil --import" in sb and "--sbat /usr/share/grub/sbat.csv" in sb and "shimx64.efi" in sb,
     "Secure Boot helper: key of this computer, shim, signed GRUB and kernels, enrolment", "Secure Boot helper missing")
need((ROOT / "usr/share/libalpm/hooks/zz-choutesos-secureboot.hook").is_file(), "kernels signed again after updates (hook)",
     "Secure Boot hook missing")
need((ROOT / apps / "SecureBootPage.qml").is_file(), "Settings > Secure Boot page", "Secure Boot page missing")
online = text("usr/lib/choutes/calamares/install-kernel.sh")   # pack 327: with the kernel step
need("Installing the NVIDIA driver" in online, "installer: NVIDIA driver for an NVIDIA card", "installer has no NVIDIA step")
folder = text("usr/share/icons/Choutes-purple/places/scalable/folder.svg")
orange = text("usr/share/icons/Choutes-accent-orange/places/scalable/folder.svg")
need("ChoutesOS folder" in folder and "ChoutesOS folder" in orange and "#9660f8" not in orange.lower(),
     "icons: ChoutesOS folders, also in the accent colours", "the folders are not the ChoutesOS ones")
need("ChoutesOS for this computer" in text("usr/share/calamares/branding/choutes/summaryq.qml")
     and not (ROOT / "usr/share/calamares/branding/choutes/kernel.qml").exists(),
     "installer: Summary shows kernel, Btrfs, GRUB, Helium, NVIDIA; no Kernel page", "installer summary not changed")
for x in ok:
    print("ok    " + x)
for x in bad:
    print("FAIL  " + x)
sys.exit(1 if bad else 0)
