# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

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
- Installer launcher with an internet connection check: Connect to Wi-Fi or Continue Offline.
- `scripts/qemu.sh --offline` for installation tests without network.
- NVIDIA driver sets on the image (`scripts/prepare-drivers.sh`): the NVIDIA open kernel modules and the NVIDIA 580 legacy driver, with their dependencies, for installation without internet. `linux-lts-headers` and `dkms` are part of the image so the kernel modules can be built for both kernels.
- *Safe graphics* boot entry (`nomodeset`) for graphics cards that do not show the live session.
- `nodeps` option for AUR packages whose build needs none of their dependencies.

### Fixed

- The bundled Flatpak installation is stored as an archive in the profile and unpacked by a pacman hook inside the image, because the profile copy of mkarchiso drops file modes and ownership and corrupted OSTree objects; the build now checks the repository inside the finished SquashFS image.

### Changed

- ProtonPlus replaces ProtonUp-Qt; ElyPrism Launcher is no longer bundled.
- The installer starts with the Plasma integration, so it uses the ChoutesOS dark colours, fonts, and icons.
- The full OSTree check of the bundled applications runs for release images only.

- The installer shortcut of the live session uses an optical disc icon.
- Inter and JetBrains Mono fonts replace Hack in the package list.
- Bazaar, Gwenview, Okular, and KCalc are Flatpak applications instead of native packages.
- `unarchiver` provides the `unar` command from the requested archive tools.
