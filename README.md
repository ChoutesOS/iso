<p align="center">
  <img src="https://raw.githubusercontent.com/ChoutesOS/.github/main/assets/banner.png" alt="ChoutesOS" width="100%">
</p>

<p align="center">
  <a href="https://choutes.com"><b>Website</b></a> &nbsp;&middot;&nbsp;
  <a href="https://discord.gg/nYdsKv7Fra"><b>Discord</b></a> &nbsp;&middot;&nbsp;
  <a href="https://sociabuzz.com/choutesos/donate"><b>Donate</b></a>
</p>

# choutesos-iso

Build profile for the ChoutesOS live and installation ISO, based on [archiso](https://wiki.archlinux.org/title/Archiso).

## Status

This repository is private. It produces the ChoutesOS images; the first release is ChoutesOS 2026.11.06. Installed systems are updated through the ChoutesOS package repository (built from choutes-pkgs, published in ChoutesOS/packages); a new image is built only when the installation medium itself must change.

## Repository layout

| Path | Contents |
| --- | --- |
| `profile/applications.yaml` | The application and package manifest: native packages, AUR packages, and the bundled Flatpak applications |
| `profile/` | The ChoutesOS overlay for the archiso `releng` profile: boot configuration and files for the live system |
| `scripts/build.sh` | Builds the ISO |
| `scripts/build-aur.sh` | Builds the AUR packages of the manifest at their pinned versions into the local repository |
| `scripts/prepare-flatpaks.sh` | Prepares the Flatpak system installation that is bundled in the image |
| `scripts/manifest.py` | Reads the manifest for the other scripts |
| `scripts/trust-key.sh` | Adds the ChoutesOS package signing key to your pacman keyring |
| `scripts/qemu.sh` | Boots an ISO in QEMU/KVM, in UEFI or BIOS mode, with or without network |

## Applications

Graphical applications are Flatpaks from Flathub; the ChoutesOS App Store (in `choutesos-welcome`) installs applications from Flathub, the Arch repositories, and the AUR, and installs the updates. Applications that need native integration are native packages: Steam, Vesktop (`vesktop-bin`), Spectacle, the Helium browser, `paru`, and the KDE system applications. `profile/applications.yaml` lists every application with its source.

The Flatpak applications, their runtimes, and their extensions are downloaded when the image is built and stored in the image as a complete Flatpak system installation (`/var/lib/flatpak`, an OSTree repository with deployed applications). The installer copies it to the new system together with everything else, so installation needs no internet connection and no application is downloaded after the first start. Flathub stays configured, so the applications are updated normally afterwards. The exact refs and commits of every build are written to `applications.lock` next to the ISO.

## Building

Requirements: an Arch Linux system with `archiso`, `flatpak`, `ostree`, `python-yaml`, `sudo`, an internet connection, and about 40 GB of free disk space.

1. Check out [choutes-pkgs](https://github.com/ChoutesOS/choutes-pkgs) next to this repository and build its repository with `scripts/release.sh` (output in `out/x86_64`).
2. Run `scripts/build-aur.sh` as a normal user. It builds the AUR packages of the manifest into the local repository `choutesos-local`.
3. Run `scripts/trust-key.sh` once, then `scripts/build.sh`. Use `scripts/build.sh --release` for the smaller, slower compression used for published images.

The build writes the ISO, its SHA-256 checksum, and its application lock file to `~/choutesos-work/iso-build/out`. See the comments at the top of `scripts/build.sh` for the environment variables that change these locations.

## Testing in a virtual machine

```
scripts/qemu.sh --uefi path/to/choutesos.iso
scripts/qemu.sh --bios path/to/choutesos.iso
scripts/qemu.sh --uefi --disk ~/vm/choutesos.qcow2 path/to/choutesos.iso
scripts/qemu.sh --uefi --offline --disk ~/vm/choutesos.qcow2 path/to/choutesos.iso
```

The forms with `--disk` create a 40 GiB virtual disk for testing the installer; `--offline` removes the network card to test an installation without internet. UEFI mode needs `edk2-ovmf`.

## Live session and first start

The installation medium starts directly into the installer, full screen; the Plasma desktop shell (panel and desktop) is not started. The installer's Network page offers to install offline or to connect to Wi-Fi or a network cable first. When the installer is closed without restarting, a menu offers to open it again, restart, or shut down. Before the computer restarts, the boot splash asks to remove the installation medium. No account is created during installation: at the first start of the installed system, Plasma Setup asks for the language, keyboard, time zone, network, and computer name, and creates the first account.

## Version

Images are named after their build date, for example `choutesos-2026.11.06-x86_64.iso`. The installer shows the same version (`VERSION_ID` in `os-release` of the live system).

## Kernels

The system requirements are listed on the [ChoutesOS GitHub profile](https://github.com/ChoutesOS).

The image boots the [XanMod](https://xanmod.org) kernel by default, using the prebuilt `x86-64-v2` binaries published by the XanMod project (`linux-xanmod-linux-bin-x64v2`). The Arch Linux LTS kernel (`linux-lts`) is included as a second boot entry for computers that do not start with XanMod. The installer copies both kernels to the installed system.

## Boot menu

The boot menu of the image is hidden by default. Hold any key (UEFI) or press `Shift` (BIOS) right after the firmware logo to show it. Besides the default entry it offers the LTS kernel and *safe graphics* (`nomodeset`), for graphics cards that do not show the live session. The firmware boot menu of the computer is not affected.

## Known limits

- Secure Boot is not supported. Disable it in your firmware settings to boot the ISO.
- The Plasma session is Wayland. A virtual machine needs a graphics device with KMS support, such as `virtio-vga`.
- The default kernel needs a processor with x86-64-v2 support (Intel processors since 2008 and AMD processors since 2011, approximately). Use the LTS kernel entry on older processors; the installer then makes the LTS kernel the default.
- Proprietary NVIDIA drivers are not included. The open-source Nouveau driver is used instead.

## Related repositories

- [choutes-pkgs](https://github.com/ChoutesOS/choutes-pkgs): package sources and pacman repository tooling
- [choutesos-calamares-config](https://github.com/ChoutesOS/choutesos-calamares-config): installer configuration

## Help and bug reports

Questions, bug reports, and ideas are handled on the [ChoutesOS Discord server](https://discord.gg/nYdsKv7Fra).

## Independence

ChoutesOS is an independent project and is not affiliated with Arch Linux.

## License

Source code and documentation in this repository are licensed under the GNU General Public License, version 3 or (at your option) any later version. See [LICENSE](LICENSE).

The ChoutesOS name, logo and wallpapers are not covered by that license.

---

<sub>© 2026 ChoutesOS. All rights reserved. ChoutesOS and the ChoutesOS logo are trademarks of ChoutesOS.<br>
Linux® is the registered trademark of Linus Torvalds in the U.S. and other countries. Arch Linux, KDE, and Plasma are trademarks of their respective owners.</sub>
