# Project status

State of the next ChoutesOS release, workstream by workstream. Updated 19 Dec 2026.

Work happens on branch `choutesos-next` of ChoutesOS/packages (package sources and Rust tarballs), ChoutesOS/iso
(image profile and CI) and ChoutesOS/installer. Every push to ChoutesOS/iso builds every package and runs the checks
in `ci/checks/` (check309 to check342, plus a start test of Files). The image (kernel, archiso, start test in QEMU)
is built only when the workflow is started by hand with `image=yes`. I start it last, when every workstream below is
finished.

Last green CI run with all packages and checks: 50438890599 (check342). Run 50443146982 builds everything pushed
since then.

| Workstream | Requirement IDs | Repository and commits | Status | Test evidence | Blockers |
|---|---|---|---|---|---|
| Audit and plan documents | runbook §2 | project docs: RUST-MIGRATION-INVENTORY, VBUG-TEST-MATRIX, WEBSITE-ROUTE-CONTENT-INVENTORY, WEBSITE-DESIGN-REFERENCE-REVIEW, DEPENDENCIES-AND-RISKS, ISO-SIZE | done | — | — |
| Rust workspace, choutes-ui, design system | rust-glass PoC, B54–B56, B76 | packages `be36503` … `3c97a61`, `9e1b321` (choutesos-desktop) | done (`DESIGN.md`, Material Lab, blur and Reduce Motion fallback in every Rust app) | unit tests; headless captures of every page; check341 | real GPU look needs the VM |
| Settings | B22, VBUG-09 | packages `be36503`, `babcade`, `3c97a61`, `9e1b321` | 23 pages, one "Find a setting"; native pages for network, Bluetooth, display, sound, power, personalization, performance, date and time, update, storage, notifications, language and keyboard, mouse and touchpad, default apps, autostart, accounts, screen lock, multitasking, privacy and firewall, Secure Boot, restore points, Cleaner; the other settings open the desktop's own settings windows | 18 tests; captures | actions untested on a real system |
| Software | VBUG-07 | packages `058ea81`, `3c97a61` | Flathub and repository search, install and remove, Library, Updates, AUR through paru when installed, AppStream icons | 6 tests; captures | installs untested on a real system |
| Files, Driver Manager, Task Manager | B05 | packages `3e85115` | done; Files removes to the Trash only; the driver helper accepts the NVIDIA modules of `linux-choutes` | tests; captures; CI Files start test | real drives and drivers need the VM |
| Windows apps, Android apps, Reset System | — | packages `59ba8a9`, `15bad4b` | done; Wine installed on demand; reset keeps the old confirmation | tests; captures | Wine, Waydroid, reset need the VM |
| System Manager | B71, B76 | packages (system-manager) | done | 10 tests; check339, check341 | — |
| Rust compositor and shell (experimental session) | VBUG-01 to VBUG-06 | packages `cefbab9`, `6f8cabb`, `54874f3` (choutesos-shell) | compositor (window and TTY), bar, dock, launcher, Search, Quick Settings, Networks, Disks, notifications, lock screen, auto-lock, workspaces, Night light, power menu, monitor hot-plug, per-screen scale; Plasma stays the default session; not in the image | 33 tests; nested run under Xvfb with screenshots | TTY, gamma and unlock with the right password need the VM |
| Plasma desktop fixes | VBUG-10, B26, B48 | packages `1376222`, `2434fec` | panel menus show only ChoutesOS entries; icons redrawn; generic tools hidden | check340, check342 | menus need the VM |
| Installer (Calamares) | VBUG-08 | installer `92cc59f`, packages `d6e0f1c` | offline wording, no network block, one kernel in the summary | check342 | — |
| Installer (Rust front end) | Rust-first | packages `3375823`, `ec6bf2c`; iso `5b10abf` | 11 steps, plan from the real Calamares configuration, dry run only | 8 tests; captures | running the Calamares modules without its pages; translations; manual partitioning; encryption |
| Package and identifier names | B65, VBUG-07 | packages `c1a459c`, `9f0fc1b`; iso `be32d0d` | clean names with pacman replaces, conflicts, provides | check340 | — |
| Old project name in shipped files | owner rule | packages `58a7657`, `ec6bf2c` | gone from text and binaries | check327, check331, check341 | — |
| Kernel | one kernel, NVIDIA, Secure Boot | ChoutesOS/kernel `a04fce1` | `linux-choutes`, NVIDIA 620 open and 580 module packages, signed modules, MOK | kernel CI 49495774985 green; artifact valid until 29 Dec 2026 | NVIDIA 580 packages must be in the online package repository |
| Image size | runbook §5 (2.0–3.0 GB) | iso `b1a89c8`, `4af98cc` | Flatpaks native, Wine on demand, only NVIDIA 620 offline; estimate about 2.95–3.1 GB with release compression | check341 | real size only from the image run |
| Website | runbook §4 | website release branch: `a45cc41`, `a647638`, `34607f4` … `3ac3d6e` | new content, download picker, Rust worker for choutes.com and help.choutes.com, glass fallbacks; previews on Cloudflare Pages | rendered at 1280 and 390; worker unit tests | `release.json` must point at the new image before the merge to `main` |
| Final image | runbook §5, §6 | — | not built | — | every row above finished first |

Details for the VM test: [docs/VM-TEST-CHECKLIST.md](docs/VM-TEST-CHECKLIST.md). Known limitations:
[docs/KNOWN-LIMITATIONS.md](docs/KNOWN-LIMITATIONS.md).
