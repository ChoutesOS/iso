# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### ChoutesOS 2026.12.26

- The installation medium starts with GRUB on UEFI computers; systemd-boot is removed from the medium. BIOS computers keep the SYSLINUX menu, the only BIOS boot mode of the image builder.
- The live system is named `choutesos`, and the medium names ChoutesOS as its publisher.

### ChoutesOS 2026.11.14

- GParted on the installation medium has the dark Breeze look of the live session, so the icons of its tool bar show (it runs as root and did not get the settings of the live session).
- The boot menu of the installation medium (BIOS) shows the ChoutesOS logo instead of the earlier one.

### ChoutesOS 2026.11.13

- The browser of the installer opens its start page (no website is opened by itself).
- fwupd for firmware updates and the Firmware Security page of Info Center.
- The live session opens the browser and GParted when the installer asks for them.
- Images are named `choutes-project-YYYY.MM.DD-stable-x86_64.iso`; the boot menu shows ChoutesOS.
- New applications: ONLYOFFICE, qBittorrent, and Haruna (Flathub), and GParted.
- The live system is named `choutes-project`; the installer launcher is Install ChoutesOS.

### ChoutesOS 2026.11.07

- Images are named with their channel: `choutes-2026.11.07-stable-x86_64.iso`.
- GNOME Boxes (Flathub) for virtual machines; KDE Partition Manager is removed (GNOME Disks stays).
- The live session never sleeps, dims, or turns the screen off while the installer runs.
- README: the trademark notice of other projects is removed.

### Changed

- The ChoutesOS App Store replaces Bazaar: Bazaar is no longer on the image.
- The image carries the ChoutesOS version through `choutes-release` 2026.11.06 as well; the build still sets `VERSION_ID` to the build date of the image.
- New installer slideshow with screenshots of ChoutesOS and of games played on it, a boot splash with a sheen of light, and the App Store in the background on the installed system.

## [2026.11.06] - 2026-11-06

First release of ChoutesOS.

### Changed

- Sleepy Launcher is no longer part of the image.
- `scripts/build.sh` keeps a given `SOURCE_DATE_EPOCH`, so an image of a release can be built again with the version of that release.

### Added

- Repository documentation, license, and changelog.
- Links to the ChoutesOS Discord server and donation page, and a Sponsor button through `FUNDING.yml`.
- ISO profile based on the archiso `releng` profile, with a Plasma live session, ChoutesOS boot menu and splash, and package list.
- Scripts to build the ISO, trust the package signing key, and boot the ISO in QEMU.
- Black boot menu splash; Plasma theme, Calamares configuration, icon theme, and monospace font in the package list.
- Hidden boot menus, removal of unused network boot hooks from the initramfs, and `pv` for copy-to-RAM progress.
- XanMod (`linux-xanmod-linux-bin-x64v2`) as the default kernel with headers, and the LTS kernel as a second boot entry.

- `profile/applications.yaml`: one manifest for the native packages, the AUR packages, and the Flatpak applications; the package list of the image is generated from it.
- Bundled Flatpak applications: a complete Flatpak system installation with all runtimes and extensions is prepared during the build and stored in the image, so installation works without internet. `applications.lock` records the exact commits.
- `scripts/build-aur.sh` builds the pinned AUR packages (including Vesktop, paru, and the Bibata cursor) before the image.
- The live session shows only the installer as soon as the computer starts: no panel, a plain background, and no desktop menu; when it is closed, a menu offers to open it again, restart, or shut down. The internet connection is chosen inside the installer.
- `plasma-setup`, which creates the first account at the first start of the installed system.
- `choutes-welcome`: the Welcome to ChoutesOS window after the first login, and Drivers & Hardware.
- Prism Launcher (Flatpak) for Minecraft.
- On the installation medium, the boot splash asks to remove the medium before the computer restarts.
- `scripts/qemu.sh --offline` for installation tests without network.
- *Safe graphics* boot entry (`nomodeset`) for graphics cards that do not show the live session.
- `switcheroo-control` for computers with two graphics processors, `libva-intel-driver` for video decoding on Intel graphics older than Broadwell, and `lib32-vulkan-nouveau` for 32-bit Vulkan games on NVIDIA graphics.

### Fixed

- The image build stops programs that a package left running in the new root and removes the mounts left there, so that the image can no longer contain the `/proc` of the build computer; the build checks that `/proc`, `/sys`, and `/dev` of the image are empty.
- The image build no longer fails when a package of the ChoutesOS repository, such as `plasma-setup`, was rebuilt with the same version: its cached copy is removed first.
- The bundled Flatpak installation is stored as an archive in the profile and unpacked by a pacman hook inside the image, because the profile copy of mkarchiso drops file modes and ownership and corrupted OSTree objects; the build now checks the repository inside the finished SquashFS image.

### Changed

- The global themes Breeze Dark and Breeze Twilight are not installed (pacman `NoExtract`); ChoutesOS Dark and ChoutesOS Light take their place. Breeze stays, because Plasma builds the lock screen and other screens of every global theme on it.
- The image version is the build date (`YYYY.MM.DD`), in the file name of the image and in the installer; an earlier test image of the same day is replaced.
- The installer uses the Bibata cursor.
- The repository is private; README links point to the ChoutesOS Discord server and choutes.com.
- The live session starts without the Plasma desktop shell and without the splash screen, so only the installer is visible.
- Image versions are year and month (`2026.11`) instead of the build date.
- Mission Center is no longer included.
- No kernel or udev messages before the boot splash of the installation medium.
- ProtonPlus replaces ProtonUp-Qt; ElyPrism Launcher is no longer bundled.
- The installer starts with the Plasma integration, so it uses the ChoutesOS dark colours, fonts, and icons.
- The full OSTree check of the bundled applications runs for release images only.

- Inter and JetBrains Mono fonts replace Hack in the package list.
- Bazaar, Gwenview, Okular, and KCalc are Flatpak applications instead of native packages.
- `unarchiver` provides the `unar` command from the requested archive tools.
