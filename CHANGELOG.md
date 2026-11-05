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

### Changed

- The installer shortcut of the live session uses an optical disc icon.
- Inter and JetBrains Mono fonts replace Hack in the package list.
