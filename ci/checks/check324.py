#!/usr/bin/env python3
"""Pack 324: checks of the built packages: Settings shows the KDE settings modules inside its window, the design of
choutes.com in the ChoutesOS apps, Poppins, Software and Task Manager fixes. check324.py ROOT"""
import sys
from pathlib import Path

ROOT = Path(sys.argv[1])
ok, bad = [], []


def text(rel):
    try:
        return (ROOT / rel).read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError):
        return ""


def need(cond, good, fail):
    (ok if cond else bad).append(good if cond else fail)


Q = "usr/lib/qt6/qml/org/choutes/kcmhost"
need((ROOT / Q / "libchoutes_kcmhostplugin.so").is_file() and "plugin choutes_kcmhostplugin" in text(f"{Q}/qmldir"),
     "Settings: the module host org.choutes.kcmhost is built", "Settings: the module host is missing")
apps = "usr/share/choutes/apps"
kp = text(f"{apps}/KcmPage.qml")
need("import org.choutes.kcmhost" in kp and "view.save()" in kp and "view.defaults()" in kp and "view.load()" in kp,
     "Settings: KDE modules open inside the window with Apply, Reset and Defaults", "Settings: KcmPage is not the new one")
mp = text(f"{apps}/ModulesPage.qml")
need('source: "KcmPage.qml"' in mp and "root.module = m.id" in mp,
     "Settings: a KDE row opens the module inside (only apps open in their own window)", "Settings: KDE rows still open other windows")
prog = text("usr/lib/choutes/apps/choutes-apps")
need("app = QApplication(sys.argv)" in prog, "ChoutesOS apps: QApplication (needed by the KDE modules)", "ChoutesOS apps: still QGuiApplication")
need('"bg": "#0B0B10"' in prog and '"accent": "#8B5CF6"' in prog, "ChoutesOS apps: the colours of choutes.com", "ChoutesOS apps: not the colours of choutes.com")
need("tmEndMany" in prog and "NoDisplay=true" in prog, "Task Manager: apps grouped, system services not listed as apps", "Task Manager: not the pack 324 one")
need("// pack 324: application page" in text(f"{apps}/Store.qml") and "id: detailsCol" in text(f"{apps}/Store.qml"),
     "Software: the application card shows (pack 324 page)", "Software: the application page is the broken one")
need('"#24164A"' in text(f"{apps}/DriverManager.qml") and '"#0F2E73"' not in text(f"{apps}/DriverManager.qml"),
     "ChoutesOS apps: one banner style (violet and indigo)", "ChoutesOS apps: the banners still differ")
fonts = [ROOT / "usr/share/fonts/choutes" / f"Poppins-{w}.ttf" for w in ("Regular", "Medium", "Bold", "Light")]
need(all(f.is_file() and f.stat().st_size > 100000 for f in fonts), "fonts: Poppins (headings of choutes.com)", "fonts: Poppins missing")
need("pack 324: lock screen fonts" in text("usr/share/choutes/lockscreen/ChoutesLock.qml"), "lock screen: Poppins", "lock screen: not the pack 324 one")
need('"Poppins"' in text("usr/share/sddm/themes/choutes/Main.qml"), "login screen: Poppins", "login screen: not the pack 324 one")
need("createRadialGradient" in text("usr/share/calamares/branding/choutes/SetupPage.qml")
     and '"#0B0B10"' in text("usr/share/calamares/branding/choutes/SetupPage.qml"),
     "Setup: the background and light of choutes.com", "Setup: not the pack 324 look")
for x in ok:
    print("ok    " + x)
for x in bad:
    print("FAIL  " + x)
sys.exit(1 if bad else 0)
