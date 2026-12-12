<p align="center">
  <img src="https://raw.githubusercontent.com/Choutes-Project/.github/main/assets/banner.png" alt="Choutes Project" width="100%">
</p>

<p align="center">
  <a href="https://choutes.com"><b>Website</b></a> &nbsp;&middot;&nbsp;
  <a href="https://discord.gg/nYdsKv7Fra"><b>Discord</b></a> &nbsp;&middot;&nbsp;
  <a href="https://sociabuzz.com/choutesproject/tribe"><b>Donate</b></a>
</p>

# choutes-iso

Build profile for the Choutes Project live and installation ISO, based on [archiso](https://wiki.archlinux.org/title/Archiso).

## Status

This repository is private. It produces the Choutes Project images; the first release is Choutes Project 2026.11.06. Installed systems are updated through the Choutes Project package repository (built from choutes-pkgs, published in Choutes-Project/packages); a new image is built only when the installation medium itself must change.

## Repository layout

| Path | Contents |
| --- | --- |
| `profile/applications.yaml` | The application and package manifest: native packages, AUR packages, and the bundled Flatpak applications |
| `profile/` | The Choutes Project overlay for the archiso `releng` profile: boot configuration and files for the live system |
| `scripts/build.sh` | Builds the ISO |
| `scripts/build-aur.sh` | Builds the AUR packages of the manifest at their pinned versions into the local repository |
| `scripts/prepare-flatpaks.sh` | Prepares the Flatpak system installation that is bundled in the image |
| `scripts/manifest.py` | Reads the manifest for the other scripts |
| `scripts/trust-key.sh` | Adds the Choutes Project package signing key to your pacman keyring |
| `scripts/qemu.sh` | Boots an ISO in QEMU/KVM, in UEFI or BIOS mode, with or without network |

## Applications

Graphical applications are Flatpaks from Flathub; the Choutes Project Store (in `choutes-welcome`) installs applications from Flathub, the Arch repositories, and the AUR, and installs the updates. Applications that need native integration are native packages: Steam, Discord, Spectacle, the Helium browser, `paru`, and the KDE system applications. `profile/applications.yaml` lists every application with its source.

The Flatpak applications, their runtimes, and their extensions are downloaded when the image is built and stored in the image as a complete Flatpak system installation (`/var/lib/flatpak`, an OSTree repository with deployed applications). The installer copies it to the new system together with everything else, so installation needs no internet connection and no application is downloaded after the first start. Flathub stays configured, so the applications are updated normally afterwards. The exact refs and commits of every build are written to `applications.lock` next to the ISO.

## Building

Requirements: an Arch Linux system with `archiso`, `flatpak`, `ostree`, `python-yaml`, `sudo`, an internet connection, and about 40 GB of free disk space.

1. Check out [choutes-pkgs](https://github.com/Choutes-Project/choutes-pkgs) next to this repository and build its repository with `scripts/release.sh` (output in `out/x86_64`).
2. Run `scripts/build-aur.sh` as a normal user. It builds the AUR packages of the manifest into the local repository `choutes-local`.
3. Run `scripts/trust-key.sh` once, then `scripts/build.sh`. Use `scripts/build.sh --release` for the smaller, slower compression used for published images.

The build writes the ISO, its SHA-256 checksum, and its application lock file to `~/choutes-work/iso-build/out`. See the comments at the top of `scripts/build.sh` for the environment variables that change these locations.

## Testing in a virtual machine

```
scripts/qemu.sh --uefi path/to/choutes.iso
scripts/qemu.sh --bios path/to/choutes.iso
scripts/qemu.sh --uefi --disk ~/vm/choutes.qcow2 path/to/choutes.iso
scripts/qemu.sh --uefi --offline --disk ~/vm/choutes.qcow2 path/to/choutes.iso
```

The forms with `--disk` create a 40 GiB virtual disk for testing the installer; `--offline` removes the network card to test an installation without internet. UEFI mode needs `edk2-ovmf`.

## Live session and first start

The installation medium starts directly into the installer; the Plasma desktop shell (panel and desktop) is not started. The installer's Network page offers to install offline or to connect to Wi-Fi or a network cable first. When the installer is closed without restarting, a menu offers to open it again, restart, or shut down. Before the computer restarts, the boot splash asks to remove the installation medium. No account is created during installation: at the first start of the installed system, Plasma Setup asks for the language, keyboard, time zone, network, and computer name, and creates the first account.

## Version

Images are named after the ChoutesOS version and the build ID, for example `choutesos-27-private-test-20261212-x86_64.iso` for a private test image. The installer shows the version (`VERSION_ID=27` in `os-release`); the build date is `BUILD_ID`. ChoutesOS versions are numbers (27, 27.1, 27.2), never dates. The medium starts with GRUB on UEFI computers and with SYSLINUX on BIOS computers (archiso has no GRUB mode for BIOS).

## Kernels

The image boots `linux-lts` of Arch Linux; the installer installs ChoutesOS Modern or ChoutesOS LTS ([choutesos-kernel](https://github.com/ChoutesOS/choutesos-kernel)). The Arch Linux LTS kernel (`linux-lts`) is used by the compatibility mode of the boot menu. On x86-64-v3 processors the installation needs the internet and installs `linux-choutesproject`, which becomes the default; both LTS kernels stay installed.

## Boot menu

The boot menu of the image is shown for 10 seconds with two choices: install Choutes Project, or the compatibility mode (basic graphics with `nomodeset` and the Arch Linux LTS kernel) for computers or graphics cards that do not show the installer.

## Known limits

- Secure Boot is not supported. Disable it in your firmware settings to boot the ISO.
- The Plasma session is Wayland. A virtual machine needs a graphics device with KMS support, such as `virtio-vga`.
- The default kernel needs a processor with x86-64-v2 support (Intel processors since 2008 and AMD processors since 2011, approximately). Use the LTS kernel entry on older processors; the installer then makes the LTS kernel the default.
- Proprietary NVIDIA drivers are not included. The open-source Nouveau driver is used instead.

## Related repositories

- [choutes-pkgs](https://github.com/Choutes-Project/choutes-pkgs): package sources and pacman repository tooling
- [choutes-calamares-config](https://github.com/Choutes-Project/choutes-calamares-config): installer configuration

## Help and bug reports

Questions, bug reports, and ideas are handled on the [Choutes Project Discord server](https://discord.gg/nYdsKv7Fra).

## Independence

Choutes Project is an independent project and is not affiliated with Arch Linux.

## License

Source code and documentation in this repository are licensed under the GNU General Public License, version 3 or (at your option) any later version. See [LICENSE](LICENSE).

The Choutes Project name, logo and wallpapers are not covered by that license.

---

<sub>© 2026 Choutes Project. All rights reserved. Choutes Project and the Choutes Project logo are trademarks of Choutes Project.</sub>
