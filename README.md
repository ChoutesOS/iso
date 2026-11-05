<p align="center">
  <img src="https://raw.githubusercontent.com/ChoutesOS/.github/main/assets/banner.png" alt="ChoutesOS" width="100%">
</p>

<p align="center">
  <a href="https://choutes.com">Website</a> &middot;
  <a href="https://github.com/ChoutesOS/choutesos/discussions">Discussions</a> &middot;
  <a href="https://discord.gg/nYdsKv7Fra">Discord</a> &middot;
  <a href="https://github.com/ChoutesOS/choutesos/issues/new/choose">Report an issue</a> &middot;
  <a href="https://github.com/ChoutesOS/.github/blob/main/CONTRIBUTING.md">Contributing</a> &middot;
  <a href="https://sociabuzz.com/choutesos/donate">Donate</a>
</p>
<p align="center">
  <img alt="License: GPL-3.0-or-later" src="https://img.shields.io/badge/license-GPL--3.0--or--later-5B18E5">
  <img alt="Based on Arch Linux" src="https://img.shields.io/badge/based%20on-Arch%20Linux-9660F8">
  <img alt="Desktop: KDE Plasma" src="https://img.shields.io/badge/desktop-KDE%20Plasma-26223C">
  <a href="https://discord.gg/nYdsKv7Fra"><img alt="Join the Discord server" src="https://img.shields.io/badge/chat-Discord-9660F8"></a>
  <a href="https://sociabuzz.com/choutesos/donate"><img alt="Donate" src="https://img.shields.io/badge/donate-Sociabuzz-5B18E5"></a>
</p>

# choutesos-iso

Build profile for the ChoutesOS live and installation ISO, based on [archiso](https://wiki.archlinux.org/title/Archiso).

## Status

ChoutesOS is under active development and no ISO has been released yet. The profile in this repository produces development builds that are used for testing. Release images will be announced in the [official hub](https://github.com/ChoutesOS/choutesos) when a first image is published.

## Repository layout

| Path | Contents |
| --- | --- |
| `profile/applications.yaml` | The application and package manifest: native packages, AUR packages, and the bundled Flatpak applications |
| `profile/` | The ChoutesOS overlay for the archiso `releng` profile: boot configuration and files for the live system |
| `scripts/build.sh` | Builds the ISO |
| `scripts/build-aur.sh` | Builds the AUR packages of the manifest at their pinned versions into the local repository |
| `scripts/prepare-flatpaks.sh` | Prepares the Flatpak system installation that is bundled in the image |
| `scripts/prepare-drivers.sh` | Collects the NVIDIA driver sets of the manifest for the image |
| `scripts/manifest.py` | Reads the manifest for the other scripts |
| `scripts/trust-key.sh` | Adds the ChoutesOS package signing key to your pacman keyring |
| `scripts/qemu.sh` | Boots an ISO in QEMU/KVM, in UEFI or BIOS mode, with or without network |

## Applications

Graphical applications are Flatpaks from Flathub, with Bazaar as the application store. Applications that need native integration are native packages: Steam, Vesktop (`vesktop-bin`), Spectacle, the Helium browser, `paru`, and the KDE system applications. `profile/applications.yaml` lists every application with its source.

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

## Graphics drivers

AMD and Intel graphics use the drivers of the kernel and Mesa. The NVIDIA drivers are on the image as two driver sets in `/usr/share/choutesos/drivers`, collected during the build with every dependency that the image does not contain:

| Set | Graphics cards |
| --- | --- |
| `nvidia-open` | GeForce GTX 16, RTX 20 series and newer (Turing and newer): NVIDIA open kernel modules |
| `nvidia-580xx` | GeForce GTX 750 to GTX 10 series and Titan V (Maxwell, Pascal, Volta): NVIDIA 580 legacy driver, built from the AUR |

The live session uses the open-source Nouveau driver for NVIDIA graphics. The installer installs the set that matches the graphics card, without internet, and removes the sets from the new system. Older NVIDIA cards keep Nouveau. The boot menu has a *safe graphics* entry (`nomodeset`) for graphics cards that do not show the live session.

## Kernels

The system requirements are listed in the [official hub](https://github.com/ChoutesOS/choutesos#system-requirements).

The image boots the [XanMod](https://xanmod.org) kernel by default, using the prebuilt `x86-64-v2` binaries published by the XanMod project (`linux-xanmod-linux-bin-x64v2`). The Arch Linux LTS kernel (`linux-lts`) is included as a second boot entry for computers that do not start with XanMod. The installer copies both kernels to the installed system.

## Boot menu

The boot menu of the image is hidden by default. Hold any key (UEFI) or press `Shift` (BIOS) right after the firmware logo to show it. The firmware boot menu of the computer is not affected.

## Known limits

- Secure Boot is not supported. Disable it in your firmware settings to boot the ISO.
- The Plasma session is Wayland. A virtual machine needs a graphics device with KMS support, such as `virtio-vga`.
- The default kernel needs a processor with x86-64-v2 support (Intel processors since 2008 and AMD processors since 2011, approximately). Use the LTS kernel entry on older processors; the installer then makes the LTS kernel the default.
- NVIDIA no longer supports cards older than Maxwell (Kepler and earlier), and its last drivers for them are not maintained for current kernels; those cards use Nouveau.
- The NVIDIA driver cannot be tested in a virtual machine.

## Related repositories

- [choutesos](https://github.com/ChoutesOS/choutesos): official hub for bug reports, feature requests, and discussions
- [choutesos-iso](https://github.com/ChoutesOS/choutesos-iso): ISO build profile
- [choutesos-calamares-config](https://github.com/ChoutesOS/choutesos-calamares-config): installer configuration
- [choutes-pkgs](https://github.com/ChoutesOS/choutes-pkgs): package sources and pacman repository tooling

## Getting help and contributing

Report problems and ask questions in the [official hub](https://github.com/ChoutesOS/choutesos). To contribute, read the [contributing guide](https://github.com/ChoutesOS/.github/blob/main/CONTRIBUTING.md) and the [code of conduct](https://github.com/ChoutesOS/.github/blob/main/CODE_OF_CONDUCT.md).

## Independence

ChoutesOS is an independent project and is not affiliated with Arch Linux.

## License

Source code and documentation in this repository are licensed under the GNU General Public License, version 3 or (at your option) any later version. See [LICENSE](LICENSE).

The ChoutesOS name, logo and wallpapers are not covered by that license.
