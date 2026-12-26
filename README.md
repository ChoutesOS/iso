<p align="center">
  <img src="https://raw.githubusercontent.com/ChoutesOS/.github/main/assets/banner.png" alt="ChoutesOS" width="100%">
</p>

<p align="center">
  <a href="https://choutes.com"><b>Website</b></a> &nbsp;&middot;&nbsp;
  <a href="https://discord.gg/nYdsKv7Fra"><b>Discord</b></a> &nbsp;&middot;&nbsp;
  <a href="https://sociabuzz.com/choutesproject/tribe"><b>Donate</b></a>
</p>

# ChoutesOS ISO

Build profile for the ChoutesOS live and installation ISO, based on [archiso](https://wiki.archlinux.org/title/Archiso).

## Online installation medium (branch `online`)

The medium has the installer only and no version: `bash build-iso.sh` builds `choutesos-x86_64.iso`
(live system: `profile/live-packages.x86_64`). The installer installs ChoutesOS from the internet: every
package of `profile/applications.yaml` from the Arch repositories (at the ChoutesOS date) and the ChoutesOS
repository, the AUR packages from the medium, the kernel `linux-choutes`, the updates and the Flatpak
applications. The installed system gets its version from `choutes-release`. The installer is the branch
`online` of ChoutesOS/installer (`installer-pkg/PKGBUILD`).

## Status

This repository is public. It produces the ChoutesOS installation medium. Installed systems are updated through the ChoutesOS package repository (packages.choutes.com, built from [ChoutesOS/pkgbuilds](https://github.com/ChoutesOS/pkgbuilds)); a new medium is built only when the installation medium itself must change.

## Repository layout

| Path | Contents |
| --- | --- |
| `build-iso.sh` | Builds the medium on your computer in one command |
| `installer-pkg/` | The installer package of the medium (branch `online` of ChoutesOS/installer) |
| `profile/applications.yaml` | The application and package manifest: native packages, AUR packages and Flatpak applications |
| `profile/live-packages.x86_64` | The packages of the live system |
| `profile/` | The ChoutesOS overlay for the archiso `releng` profile: boot configuration and files for the live system |
| `scripts/build.sh` | Builds the ISO |
| `scripts/mkarchiso-bios-grub.sh` | The GRUB boot mode for BIOS computers, added to the image builder by `scripts/build.sh` |
| `scripts/build-aur.sh` | Builds the AUR packages of the manifest at their pinned versions into the local repository |
| `scripts/prepare-flatpaks.sh` | Prepares a Flatpak system installation from the manifest |
| `scripts/manifest.py` | Reads the manifest for the other scripts |
| `scripts/trust-key.sh` | Adds the ChoutesOS package signing key to your pacman keyring |
| `scripts/qemu.sh` | Boots an ISO in QEMU/KVM, in UEFI or BIOS mode, with or without network |

## Applications

The installer installs every application of `profile/applications.yaml` from the internet: native packages from the Arch repositories and the ChoutesOS repository, the AUR packages built into the medium, and Flatpak applications from Flathub. On the installed system, Software installs applications and their updates, and Settings > Updates installs the system updates.

## Building

Requirements: a ChoutesOS or Arch-based computer with `archiso`, `grub`, `base-devel`, `git`, `python-yaml` and `squashfs-tools`, the ChoutesOS signing key in the pacman keyring (`scripts/trust-key.sh`), `sudo` and an internet connection.

Run `bash build-iso.sh` as your user (`bash build-iso.sh --release` for the smaller, slower compression of published images). It checks the tools, builds the AUR packages and the installer into a local repository, then builds the medium with `scripts/build.sh`. The result is `~/choutes-work/iso-online/out/choutesos-x86_64.iso` and its SHA-256 checksum.

## Testing in a virtual machine

```
scripts/qemu.sh --uefi path/to/choutes.iso
scripts/qemu.sh --bios path/to/choutes.iso
scripts/qemu.sh --uefi --disk ~/vm/choutes.qcow2 path/to/choutes.iso
scripts/qemu.sh --uefi --offline --disk ~/vm/choutes.qcow2 path/to/choutes.iso
```

The forms with `--disk` create a 40 GiB virtual disk for testing the installer; `--offline` removes the network card to test an installation without internet. UEFI mode needs `edk2-ovmf`.

## Live session and first start

The installation medium starts directly into the installer; the desktop panel is not started. When the installer is closed without restarting, a menu offers to open it again, restart, or shut down. Before the computer restarts, the boot splash asks to remove the installation medium. No account is created during installation: at the first start of the installed system, the first-start setup asks for the language, keyboard, time zone, network and computer name, and creates the first account.

## Version

The online medium has no version: it is named `choutesos-x86_64.iso`. The installed system gets its version from the `choutes-release` package.

## Kernels

The medium boots the Arch Linux LTS kernel (`linux-lts`) for the installer, also in the compatibility mode of the boot menu. The installer installs the ChoutesOS kernel `linux-choutes` from the internet; `linux-lts` is not kept on the installed system.

## Boot menu

The boot menu of the image is shown for 10 seconds with two choices: install ChoutesOS, or the compatibility mode (basic graphics with `nomodeset` and the Arch Linux LTS kernel) for computers or graphics cards that do not show the installer.

BIOS and UEFI computers both start the image with GRUB, from a DVD or a USB stick. The image has no systemd-boot and no SYSLINUX.

## Known limits

- Secure Boot must be turned off in the firmware settings to boot the medium.
- The desktop session is Wayland. A virtual machine needs a graphics device with KMS support, such as `virtio-vga`.
- The medium uses the open graphics drivers. A computer with NVIDIA graphics gets a notice; the NVIDIA driver is installed after the installation in Driver Manager.

## Related repositories

- [ChoutesOS/pkgbuilds](https://github.com/ChoutesOS/pkgbuilds): package sources and pacman repository tooling
- [ChoutesOS/installer](https://github.com/ChoutesOS/installer): installer configuration

## Help and bug reports

Questions, bug reports, and ideas are handled on the [ChoutesOS Discord server](https://discord.gg/nYdsKv7Fra).

## Independence

ChoutesOS is an independent project and is not affiliated with Arch Linux.

## License

Source code and documentation in this repository are licensed under the GNU General Public License, version 3 or (at your option) any later version. See [LICENSE](LICENSE).

The ChoutesOS name, logo and wallpapers are not covered by that license.

---

<sub>© 2026 ChoutesOS. All rights reserved. ChoutesOS and the ChoutesOS logo are trademarks of ChoutesOS.</sub>
