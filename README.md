# choutes-iso

The build of the ChoutesOS live and installation image, based on
[archiso](https://wiki.archlinux.org/title/Archiso). This repository is private.

Installed systems are updated through the [packages](https://github.com/ChoutesOS/packages) repository; a new
image is built only when the installation medium itself must change.

## Layout

| Path | Contents |
| --- | --- |
| `profile/applications.yaml` | The manifest of every application and package: native, AUR, and the bundled Flatpaks |
| `profile/` | The ChoutesOS overlay for the archiso `releng` profile: boot configuration and live system files |
| `scripts/build.sh` | Builds the image |
| `scripts/build-aur.sh` | Builds the AUR packages of the manifest at their pinned versions into a local repository |
| `scripts/prepare-flatpaks.sh` | Prepares the Flatpak installation that is bundled in the image |
| `scripts/manifest.py` | Reads the manifest for the other scripts |
| `scripts/trust-key.sh` | Adds the ChoutesOS package signing key to your pacman keyring |
| `scripts/qemu.sh` | Boots an image in QEMU/KVM, in UEFI or BIOS mode, with or without network |

## Building

Requirements: an Arch Linux system with `archiso`, `flatpak`, `ostree`, `python-yaml`, `sudo`, an internet
connection, and about 40 GB of free disk space.

1. Check out [choutes-pkgs](https://github.com/ChoutesOS/choutes-pkgs) next to this repository and build its
   repository with `scripts/release.sh` (output in `out/x86_64`). `scripts/build.sh` looks for it in
   `../choutes-pkgs/out/x86_64`; set `CHOUTES_PKG_REPO` if your folder has another name.
2. Run `scripts/build-aur.sh` as a normal user. It builds the AUR packages into the local repository
   `choutes-local`.
3. Run `scripts/trust-key.sh` once, then `scripts/build.sh`. Use `scripts/build.sh --release` for the smaller,
   slower compression of published images.

The image, its SHA-256 checksum, and its application lock file are written to `~/choutes-work/iso-build/out`.
The comments at the top of `scripts/build.sh` list the variables that change these locations.

## Testing in a virtual machine

```sh
scripts/qemu.sh --uefi path/to/choutes.iso
scripts/qemu.sh --bios path/to/choutes.iso
scripts/qemu.sh --uefi --disk ~/vm/choutes.qcow2 path/to/choutes.iso
scripts/qemu.sh --uefi --offline --disk ~/vm/choutes.qcow2 path/to/choutes.iso
```

`--disk` creates a 40 GiB virtual disk for testing the installer, and `--offline` removes the network card to
test an installation without internet. UEFI mode needs `edk2-ovmf`.

## How the image works

- **Applications:** graphical applications are Flatpaks from Flathub. They are downloaded at build time and
  stored in the image as a complete Flatpak installation, so installing needs no internet connection.
  Applications that need native integration are native packages: Steam, Vesktop, Spectacle, the Helium browser,
  `paru`, and the KDE system applications. The exact refs and commits of every build are written to
  `applications.lock` next to the image.
- **Live session:** the medium starts directly into the installer, which offers to install offline or to connect
  to a network first. Closing the installer opens a menu to start it again, restart, or shut down.
- **First start:** no account is created during installation. At the first start, Plasma Setup asks for the
  language, keyboard, time zone, network, and computer name, and creates the first account.
- **Kernels:** the image boots the XanMod kernel (`linux-xanmod-linux-bin-x64v2`) by default, with the Arch Linux
  LTS kernel (`linux-lts`) as a second entry for older processors. The installer copies both.
- **Boot menu:** hidden by default. Hold any key (UEFI) or press `Shift` (BIOS) right after the firmware logo to
  show it. It offers the LTS kernel and *safe graphics* (`nomodeset`).
- **Version:** images are named after their build date and channel, for example
  `choutes-2026.11.07-stable-x86_64.iso`. The installer shows the same version.

## Known limits

- Secure Boot is not supported; disable it in the firmware settings to boot the image.
- The Plasma session is Wayland, so a virtual machine needs a graphics device with KMS support, such as
  `virtio-vga`.
- The default kernel needs an x86-64-v2 processor (Intel since about 2008, AMD since about 2011). Older
  processors use the LTS kernel entry.
- Proprietary NVIDIA drivers are not included; the open-source Nouveau driver is used.

## Related repositories

- [choutes-pkgs](https://github.com/ChoutesOS/choutes-pkgs): the package sources
- [choutes-calamares-config](https://github.com/ChoutesOS/choutes-calamares-config): the installer configuration
- [choutesos-kernel](https://github.com/ChoutesOS/choutesos-kernel): Choutes Kernel

## License

GNU General Public License, version 3 or (at your option) any later version. See [LICENSE](LICENSE). The
ChoutesOS name, logo, and wallpapers are not covered by that license.

<sub>Developed by Choutes Project. ChoutesOS is not affiliated with Arch Linux.</sub>
