#!/usr/bin/env bash
# Build the Choutes Project ISO from the profile in this repository.
#
# Usage: scripts/build.sh [--release]
#
# Environment:
#   CHOUTES_PKG_REPO    Directory of the signed Choutes Project repository (default: ../choutes-pkgs/out/x86_64)
#   CHOUTES_LOCAL_REPO  Directory of the local repository with packages that are not in the
#                         Arch repositories, named choutes-local.db (default: ../localrepo/x86_64)
#   CHOUTES_WORK        Work directory (default: ~/choutes-work/iso-build)
#   CHOUTES_UNSIGNED_TEST=1  Test image from packages built on this computer (not signed);
#                         only the build accepts them, the image itself keeps checking signatures.
#   CHOUTES_FLATPAK_ROOT  Root-owned directory that keeps the bundled Flatpak installation
#                         between builds (default: /var/lib/choutes-build/flatpak). It must
#                         not be inside a home directory: Flatpak applies the extra data of
#                         some applications (for example Spotify) in a sandbox that cannot
#                         enter private home directories.
#
# Requires: archiso, flatpak, ostree, python-yaml, sudo. Run scripts/trust-key.sh once
# before the first build, and scripts/build-aur.sh before each build.
#
# The package list and the bundled Flatpak applications come from profile/applications.yaml.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKG_REPO="${CHOUTES_PKG_REPO:-${ROOT}/../choutes-pkgs/out/x86_64}"
LOCAL_REPO="${CHOUTES_LOCAL_REPO:-${ROOT}/../localrepo/x86_64}"
WORK="${CHOUTES_WORK:-${HOME}/choutes-work/iso-build}"
RELENG="/usr/share/archiso/configs/releng"
# The kernel of the image: the ChoutesOS kernel (linux-choutes), the same kernel as the installed system
# (also in the compatibility mode, with nomodeset). The names are the pkgbase of the kernel package.
KERNEL="linux-choutes"
KERNEL_LTS="linux-choutes"
PROFILE="${WORK}/profile"
OUT="${WORK}/out"
QUALITY=fast

die() { echo "error: $*" >&2; exit 1; }

case "${1:-}" in
  "") ;;
  --release) QUALITY=release ;;
  *) die "usage: $0 [--release]" ;;
esac

command -v mkarchiso >/dev/null || die "archiso is not installed (sudo pacman -S archiso)"
for tool in flatpak ostree; do
  command -v "${tool}" >/dev/null || die "${tool} is not installed (sudo pacman -S ${tool})"
done
python3 -c 'import yaml' 2>/dev/null || die "python-yaml is not installed (sudo pacman -S python-yaml)"
MANIFEST="${ROOT}/profile/applications.yaml"
FLATPAK_ROOT="${CHOUTES_FLATPAK_ROOT:-/var/lib/choutes-build/flatpak}"
[[ -d "${RELENG}" ]] || die "archiso releng profile not found at ${RELENG}"
[[ -f "${PKG_REPO}/choutes.db" ]] || die "Choutes Project repository not found: ${PKG_REPO}"
[[ -f "${LOCAL_REPO}/choutes-local.db" ]] || die "local repository not found: ${LOCAL_REPO}"
PKG_REPO="$(cd "${PKG_REPO}" && pwd)"
LOCAL_REPO="$(cd "${LOCAL_REPO}" && pwd)"

echo "==> Preparing the profile in ${PROFILE}"
# Mounts left behind by an interrupted build would be packed into the next image.
{ findmnt -rno TARGET | grep -F "${WORK}/work/" || true; } | sort -r | xargs -r -I{} sudo umount -l {}
sudo rm -rf --one-file-system "${WORK}/work" "${PROFILE}"
mkdir -p "${WORK}"
cp -a "${RELENG}" "${PROFILE}"

# Remove the parts of the stock profile that Choutes Project replaces.
rm -rf "${PROFILE}/airootfs/etc/motd" \
       "${PROFILE}/airootfs/etc/systemd/network" \
       "${PROFILE}/airootfs/etc/ssh" \
       "${PROFILE}/airootfs/etc/systemd/system/getty@tty1.service.d" \
       "${PROFILE}/airootfs/root/.automated_script.sh" \
       "${PROFILE}/airootfs/root/.zlogin" \
       "${PROFILE}/airootfs/usr/local/bin/choose-mirror" \
       "${PROFILE}/airootfs/usr/local/bin/Installation_guide" \
       "${PROFILE}/airootfs/usr/local/bin/livecd-sound"
find "${PROFILE}/airootfs/etc/systemd/system" \( -name 'systemd-networkd*' -o -name 'iwd*' -o -name 'sshd*' \
  -o -name 'reflector*' -o -name 'choose-mirror*' -o -name 'livecd-*' -o -name 'cloud-*' -o -name 'hv_*' \) \
  -exec rm -rf {} + 2>/dev/null || true

cp -a "${ROOT}/profile/airootfs/." "${PROFILE}/airootfs/"
# The main Flatpak applications are on the medium (pack 230): an archive that a pacman hook unpacks into
# /var/lib/flatpak when the image is made (the hook removes itself, see below).
rm -f "${PROFILE}/airootfs/etc/pacman.d/hooks/50-choutes-flatpak.hook"
python3 "${ROOT}/scripts/manifest.py" "${MANIFEST}" packages > "${PROFILE}/packages.x86_64"
# OCR data in English (something needs one language of tesseract; pacman would pick Afrikaans).
grep -qx 'tesseract-data-eng' "${PROFILE}/packages.x86_64" || echo tesseract-data-eng >> "${PROFILE}/packages.x86_64"
install -Dm644 /dev/null "${PROFILE}/airootfs/usr/share/choutes/applications.json"
python3 "${ROOT}/scripts/manifest.py" "${MANIFEST}" json > "${PROFILE}/airootfs/usr/share/choutes/applications.json"
cp "${ROOT}/profile/profiledef.sh" "${PROFILE}/profiledef.sh"
# Pack 322 (directive §28.2, §33.2): GRUB is the boot menu of the medium; for BIOS too when this archiso has the
# boot mode bios.grub (otherwise BIOS keeps SYSLINUX, the only BIOS mode of older archiso).
if grep -q '_make_bootmode_bios\.grub()' "$(command -v mkarchiso)"; then
  sed -i "s/'bios.syslinux'/'bios.grub'/" "${PROFILE}/profiledef.sh"
  echo "==> Boot menu of the medium: GRUB for BIOS and UEFI"
else
  echo "==> Boot menu of the medium: GRUB for UEFI; BIOS keeps SYSLINUX (this archiso has no bios.grub)"
fi
cp "${ROOT}/profile/syslinux/splash.png" "${PROFILE}/syslinux/splash.png"
siglevel=""
[[ "${CHOUTES_UNSIGNED_TEST:-0}" == 1 ]] && siglevel="SigLevel = Optional TrustAll\n"
sed -e "s|@LOCALREPO@|${LOCAL_REPO}|g" -e "s|@PKGREPO@|${PKG_REPO}|g" -e "s|@PKGSIGLEVEL@|${siglevel}|" \
  "${ROOT}/profile/pacman.conf" > "${PROFILE}/pacman.conf"
grep -q '@' "${PROFILE}/pacman.conf" && die "placeholders left in ${PROFILE}/pacman.conf"
# The Arch repositories at the fixed date of Choutes Project (the same packages as installed systems).
SNAPSHOT="${CHOUTES_SNAPSHOT:-2026/11/15}"
# The Arch Linux Archive and the other servers with the same dated archive (CHOUTES_ARCHIVE_SERVERS, checked
# by the pack): pacman takes the next server when one is too slow for a file.
: > "${WORK}/mirrorlist-snapshot"
for server in ${CHOUTES_ARCHIVE_SERVERS:-https://archive.archlinux.org}; do
  echo "Server = ${server}/repos/${SNAPSHOT}/\$repo/os/\$arch" >> "${WORK}/mirrorlist-snapshot"
done
sed -i "s|^Include = /etc/pacman.d/mirrorlist|Include = ${WORK}/mirrorlist-snapshot|" "${PROFILE}/pacman.conf"
grep -q "mirrorlist-snapshot" "${PROFILE}/pacman.conf" || die "could not set the fixed date of the Arch repositories"
# Fewer downloads at the same time: the archive servers slow down many parallel connections.
sed -i 's/^ParallelDownloads.*/ParallelDownloads = 2/' "${PROFILE}/pacman.conf"
echo "==> Arch repositories at ${SNAPSHOT}"
# Downloaded packages stay in the work folder, not in the package cache of this computer
# (mkarchiso uses the CacheDir of the profile when it is not the default one).
CACHE="${CHOUTES_PKG_CACHE:-${WORK}/pkgcache}"
mkdir -p "${CACHE}"
sed -i "/^\[options\]/a CacheDir = ${CACHE}/" "${PROFILE}/pacman.conf"
grep -q "^CacheDir = ${CACHE}/" "${PROFILE}/pacman.conf" || die "could not set the package cache"

# Kernels: boot the ChoutesOS kernel (linux-choutes, one kernel for every processor; B68-B70).
for file in "${PROFILE}"/efiboot/loader/entries/*.conf "${PROFILE}"/syslinux/*.cfg "${PROFILE}"/grub/*.cfg; do
  [[ -f "${file}" ]] || continue
  sed -i -E -e "s#/vmlinuz-linux([[:space:]]|\$)#/vmlinuz-${KERNEL}\1#g" \
            -e "s#/initramfs-linux\.img#/initramfs-${KERNEL}.img#g" "${file}"
done
entry="${PROFILE}/efiboot/loader/entries/01-archiso-linux.conf"
grep -q "vmlinuz-${KERNEL}" "${entry}" || die "could not set the kernel in ${entry}"
sed -i 's/^title .*/title    Install ChoutesOS/' "${entry}"
sys="${PROFILE}/syslinux/archiso_sys-linux.cfg"
grep -q "vmlinuz-${KERNEL}" "${sys}" || die "could not set the kernel in ${sys}"
# No entries with speech (the stock accessibility entries of archiso).
rm -f "${PROFILE}"/efiboot/loader/entries/*speech*.conf
awk 'BEGIN{skip=0} /^LABEL /{skip=($0 ~ /speech/)} !skip' "${sys}" > "${sys}.new" && mv "${sys}.new" "${sys}"
sed -i -E 's/^MENU LABEL .*(x86_64|%ARCH%).*BIOS.*/MENU LABEL Install ChoutesOS/' "${sys}"

# Compatibility mode: basic graphics (no kernel mode setting), for computers or graphics cards that do
# not show the installer.
sed -e "s#vmlinuz-${KERNEL}#vmlinuz-${KERNEL_LTS}#; s#initramfs-${KERNEL}\.img#initramfs-${KERNEL_LTS}.img#" \
    -e 's/^title .*/title    Install ChoutesOS (compatibility mode, basic graphics)/' \
    -e 's/^sort-key .*/sort-key 01b/' -e '/^options / s/$/ nomodeset/' \
    "${entry}" > "${PROFILE}/efiboot/loader/entries/01b-choutes-compatibility.conf"
grep -q 'nomodeset' "${PROFILE}/efiboot/loader/entries/01b-choutes-compatibility.conf" \
  || die "could not create the compatibility boot entry"
cat >> "${sys}" <<MENU

LABEL choutes-compatibility
TEXT HELP
For computers or graphics cards that do not show the installer: basic graphics.
ENDTEXT
MENU LABEL Install ChoutesOS (compatibility mode, basic graphics)
LINUX /%INSTALL_DIR%/boot/%ARCH%/vmlinuz-${KERNEL_LTS}
INITRD /%INSTALL_DIR%/boot/%ARCH%/initramfs-${KERNEL_LTS}.img
APPEND archisobasedir=%INSTALL_DIR% archisosearchuuid=%ARCHISO_UUID% %KERNEL_PARAMS% nomodeset
MENU

# Pack 320: GRUB is the boot loader of the medium for UEFI (directive §28.2 and §33.2; archiso's own GRUB
# mode, uefi.grub in profiledef.sh). Its menu is archiso's GRUB configuration with the ChoutesOS entries:
# "Install ChoutesOS" and the compatibility mode; the speech entries and the start tune are left out.
# BIOS computers start the medium with SYSLINUX: archiso has no GRUB mode for BIOS (see the README).
for grubcfg in "${PROFILE}/grub/grub.cfg" "${PROFILE}/grub/loopback.cfg"; do
  [[ -f "${grubcfg}" ]] || { [[ "${grubcfg}" == */loopback.cfg ]] && continue; die "the GRUB configuration of archiso is missing: ${grubcfg}"; }
  python3 - "${grubcfg}" <<'PY' || die "could not prepare the GRUB menu of the medium (${grubcfg})"
import re
import sys

path = sys.argv[1]
lines = open(path, encoding="utf-8").read().split("\n")
out, i, main_done = [], 0, False
title = re.compile(r"""^(\s*menuentry\s+)(["'])(.*?)\2""")
while i < len(lines):
    line = lines[i]
    if line.strip().startswith("play "):
        i += 1                                     # no start tune
        continue
    if re.match(r"^\s*timeout=", line):
        out.append(re.sub(r"timeout=.*", "timeout=10", line))
        i += 1
        continue
    if not title.match(line):
        out.append(line)
        i += 1
        continue
    j = i
    while j < len(lines) and lines[j].strip() != "}":
        j += 1
    block = lines[i:j + 1]
    i = j + 1
    text = "\n".join(block)
    if "archisobasedir" not in text:
        out.extend(block)
        continue
    if "accessibility" in text or "speech" in text.lower():
        continue                                   # archiso's speech entry
    if main_done:
        out.extend(block)
        continue
    main_done = True
    main = list(block)
    main[0] = title.sub(r'\1"Install ChoutesOS"', main[0], count=1)
    compat = list(block)
    compat[0] = title.sub(r'\1"Install ChoutesOS (compatibility mode, basic graphics)"', compat[0], count=1)
    compat[0] = re.sub(r"--id\s+(['\"]?)[^\s'\"]+\1", "--id 'choutesos-compatibility'", compat[0])
    compat = [l.rstrip() + " nomodeset" if l.strip().startswith("linux ") else l for l in compat]
    out.extend(main + compat)
if not main_done:
    sys.exit(f"no install entry in {path}")
open(path, "w", encoding="utf-8").write("\n".join(out))
PY
done

# Boot menu branding and boot splash; no kernel or udev messages before the splash. copytoram=n: the
# medium stays mounted (the installer reads the system image and the kernel from it; with the image
# copied to memory, archiso unmounts the medium).
grep -rl "Arch Linux" "${PROFILE}/efiboot" "${PROFILE}/syslinux" "${PROFILE}/grub" 2>/dev/null \
  | xargs -r sed -i -e 's/Arch Linux install medium/ChoutesOS/g' -e 's/Arch Linux/ChoutesOS/g'
for file in "${PROFILE}"/efiboot/loader/entries/*.conf "${PROFILE}"/syslinux/*.cfg "${PROFILE}"/grub/*.cfg; do
  [[ -f "${file}" ]] || continue
  sed -i -E '/archisobasedir/{/ splash/!s/$/ quiet splash loglevel=3 rd.udev.log_level=3 vt.global_cursor_default=0/}' "${file}"
  sed -i -E '/archisobasedir/{/ copytoram=/!s/$/ copytoram=n/}' "${file}"
  # Old AMD graphics (GCN 1.0 and 1.1: Radeon HD 7000, R5 340X, R7 240, R9 270 and others) use the
  # amdgpu driver, as with kernel 6.19 and newer: with the radeon driver of the LTS kernel the
  # picture of KDE Plasma was garbled on some of them (pack 229). Not in compatibility mode.
  sed -i -E '/archisobasedir/{/ nomodeset/!{/ amdgpu\.si_support=/!s/$/ radeon.si_support=0 amdgpu.si_support=1 radeon.cik_support=0 amdgpu.cik_support=1/}}' "${file}"
done
grep -q 'amdgpu.si_support=1' "${entry}" || die "could not set the amdgpu driver for old AMD graphics in ${entry}"
grep -q 'copytoram=n' "${entry}" || die "could not keep the medium mounted (copytoram=n) in ${entry}"
# Pack 320: the GRUB menu of the medium (UEFI) has the ChoutesOS entries and the same kernel options.
grubcfg="${PROFILE}/grub/grub.cfg"
grep -q '"Install ChoutesOS"' "${grubcfg}" || die "the GRUB menu of the medium has no Install ChoutesOS entry"
grep -q '"Install ChoutesOS (compatibility mode, basic graphics)"' "${grubcfg}" || die "the GRUB menu of the medium has no compatibility mode"
grep -q "vmlinuz-${KERNEL}" "${grubcfg}" || die "could not set the kernel in ${grubcfg}"
grep -q 'copytoram=n' "${grubcfg}" && grep -q 'amdgpu.si_support=1' "${grubcfg}" && grep -q 'quiet splash' "${grubcfg}" \
  || die "the GRUB menu of the medium does not have the ChoutesOS kernel options"
grep -q "uefi.grub" "${PROFILE}/profiledef.sh" || die "the medium does not use GRUB for UEFI"
! grep -q "uefi.systemd-boot" "${PROFILE}/profiledef.sh" || die "the medium still uses systemd-boot"
initcpio="${PROFILE}/airootfs/etc/mkinitcpio.conf.d/archiso.conf"
sed -i -E '/^HOOKS=/ s/\budev\b/udev plymouth/' "${initcpio}"
grep -q 'plymouth' "${initcpio}" || die "could not add the plymouth hook to ${initcpio}"
# Network boot hooks are not used and need packages that are not installed.
sed -i -E 's/ archiso_pxe_(common|nbd|http|nfs)//g' "${initcpio}"

# The boot menu is shown for 10 seconds: install, or compatibility mode. UEFI also offers
# Restart and Shut Down (systemd-boot).
loader="${PROFILE}/efiboot/loader/loader.conf"
if [[ -f "${loader}" ]]; then
  if grep -q '^timeout' "${loader}"; then sed -i 's/^timeout.*/timeout 10/' "${loader}"; else echo 'timeout 10' >> "${loader}"; fi
  grep -q '^auto-poweroff' "${loader}" || echo 'auto-poweroff yes' >> "${loader}"
  grep -q '^auto-reboot' "${loader}" || echo 'auto-reboot yes' >> "${loader}"
fi
syshead="${PROFILE}/syslinux/archiso_head.cfg"
if [[ -f "${syshead}" ]]; then
  sed -i -E 's/^TIMEOUT .*/TIMEOUT 100/' "${syshead}"
  sed -i '/^MENU HIDDEN/d' "${syshead}"
fi

# Pack 324: the boot menus of the medium in the ChoutesOS colours: GRUB with white text and a violet selection,
# SYSLINUX with the ChoutesOS splash and a clear help line.
for f in "${PROFILE}"/grub/*.cfg; do
  [[ -f "${f}" ]] || continue
  grep -q "menu_color_highlight" "${f}" && continue
  { printf 'set menu_color_normal=light-gray/black\nset menu_color_highlight=white/magenta\nset color_normal=light-gray/black\n'; cat "${f}"; } > "${f}.new" && mv "${f}.new" "${f}"
done
sed -i -e 's/Boot the ChoutesOS on BIOS\./Start ChoutesOS Setup on this computer (BIOS)./' "${PROFILE}"/syslinux/*.cfg 2>/dev/null || true

echo "==> Checking that every package can be found"
DB="${WORK}/db"
sudo rm -rf "${DB}"
sudo mkdir -p "${DB}/local"
echo 9 | sudo tee "${DB}/local/ALPM_DB_VERSION" >/dev/null
sudo pacman --config "${PROFILE}/pacman.conf" --dbpath "${DB}" --logfile "${WORK}/pacman-check.log" -Sy >/dev/null
missing=0
while read -r pkg; do
  [[ -z "${pkg}" || "${pkg}" == \#* ]] && continue
  if ! sudo pacman --config "${PROFILE}/pacman.conf" --dbpath "${DB}" --logfile "${WORK}/pacman-check.log" -Si "${pkg}" >/dev/null 2>&1; then
    echo "missing package: ${pkg}" >&2
    missing=1
  fi
done < "${PROFILE}/packages.x86_64"
(( missing == 0 )) || die "some packages were not found; fix profile/packages.x86_64"

# The main Flatpak applications are on the medium (bundled: true in applications.yaml: ProtonPlus, Faugus
# Launcher, Haruna, Gwenview, Okular, and more), so that the installer does not download them; the
# others come from Flathub during or after the installation (online-update.sh of
# installer-config).
mkdir -p "${OUT}"

# The image version is the build date (YYYY.MM.DD). mkarchiso names the image after it and
# adds IMAGE_VERSION to os-release; the installer shows VERSION_ID, which this hook adds
# while the image is built (the hook is removed from the image afterwards).
# SOURCE_DATE_EPOCH may be given to build an image of a release again with its version.
SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-$(date +%s)}"
VERSION="$(date --date="@${SOURCE_DATE_EPOCH}" +%Y.%m.%d)"
# Pack 320 (directive §1.4, §32.5, §37.3): the public version of ChoutesOS is a number (27, 27.1, ...)
# from choutesos-release, never a date; the build date is only the build ID of this image.
release_pkg="$(ls "${PKG_REPO}"/choutesos-release-[0-9]*.pkg.tar.zst 2>/dev/null | sort -V | tail -n 1)"
[[ -n "${release_pkg}" ]] || die "choutesos-release is not in ${PKG_REPO}"
PRODUCT_VERSION="$(bsdtar -xOf "${release_pkg}" usr/share/choutes/os-release 2>/dev/null | sed -n 's/^VERSION_ID=//p' | tr -d '"')"
[[ "${PRODUCT_VERSION}" =~ ^[0-9]+(\.[0-9]+)?$ ]] || die "the ChoutesOS version of choutesos-release is not a number such as 27 or 27.1: '${PRODUCT_VERSION}'"
BUILD_ID="$(date --date="@${SOURCE_DATE_EPOCH}" +%Y%m%d)"
ISO_VERSION="${PRODUCT_VERSION}-private-test-${BUILD_ID}"
sudo install -d "${PROFILE}/airootfs/etc/pacman.d/hooks"
sudo tee "${PROFILE}/airootfs/etc/pacman.d/hooks/zz-choutes-image-version.hook" >/dev/null <<HOOK
# remove from airootfs!
# Adds the version of this image to os-release, for the installer.

[Trigger]
Operation = Install
Type = Package
Target = choutesos-release

[Action]
Description = Adding the build ID ${BUILD_ID} of this image to os-release...
When = PostTransaction
Depends = sed
Exec = /bin/sh -c "sed -i '/^BUILD_ID=/d' /usr/lib/os-release && echo BUILD_ID=${BUILD_ID} >> /usr/lib/os-release"
HOOK
echo "==> ChoutesOS ${PRODUCT_VERSION}, private test image, build ID ${BUILD_ID}"
# An earlier test image of the same day has the same name; it is replaced.
rm -f "${OUT}/choutesos-${ISO_VERSION}-x86_64.iso" "${OUT}/choutesos-${ISO_VERSION}-x86_64.iso.sha256" \
      "${OUT}/choutesos-${ISO_VERSION}-x86_64.applications.lock"

lock="${OUT}/choutesos-${ISO_VERSION}-x86_64.applications.lock"
if [[ -z "$(CHOUTES_BUNDLED_ONLY=1 python3 "${ROOT}/scripts/manifest.py" "${MANIFEST}" flatpaks)" ]]; then
  echo "==> No Flatpak applications on the medium (applications.yaml)"
  : > "${lock}"
else
echo "==> Flatpak applications on the medium"
sudo env CHOUTES_BUNDLED_ONLY=1 bash "${ROOT}/scripts/prepare-flatpaks.sh" "${MANIFEST}" "${FLATPAK_ROOT}" "${lock}" \
  || die "the Flatpak applications for the medium could not be prepared"
sudo install -d "${PROFILE}/airootfs/var/lib"
sudo tar --zstd -cpf "${PROFILE}/airootfs/var/lib/choutes-flatpak.tar.zst" -C "${FLATPAK_ROOT}/var/lib/flatpak" . \
  || die "the Flatpak applications could not be packed"
sudo tee "${PROFILE}/airootfs/etc/pacman.d/hooks/50-choutes-flatpak.hook" >/dev/null <<'HOOK'
# remove from airootfs!
# Unpacks the main Flatpak applications of ChoutesOS into the image.

[Trigger]
Operation = Install
Type = Package
Target = flatpak

[Action]
Description = Unpacking the Flatpak applications of ChoutesOS...
When = PostTransaction
Depends = tar
Depends = zstd
Exec = /bin/sh -c "test -f /var/lib/choutes-flatpak.tar.zst && mkdir -p /var/lib/flatpak && tar --zstd -xpf /var/lib/choutes-flatpak.tar.zst --numeric-owner -C /var/lib/flatpak && rm -f /var/lib/choutes-flatpak.tar.zst"
HOOK
du -h "${PROFILE}/airootfs/var/lib/choutes-flatpak.tar.zst" | cut -f1 | sed 's/^/    packed: /'
fi

echo "==> Building the ISO (${QUALITY} compression)"
# Packages of the Choutes Project repository are rebuilt with the same version; a cached copy of an
# earlier build would fail the checksum check. Remove the cached copy of every one of them.
sudo rm -f "${CACHE}"/choutes-*.pkg.tar.zst*
for pkg in "${PKG_REPO}"/*.pkg.tar.zst; do
  sudo rm -f "${CACHE}/${pkg##*/}" "${CACHE}/${pkg##*/}.sig"
done
# mkarchiso runs pacstrap through scripts/pacstrap-wrapper, which stops programs that a package
# left running in the new root and removes mounts left there, so that the image never
# contains the /proc of this computer.
mark="${WORK}/pacstrap-wrapper.used"
sudo rm -f "${mark}"
sudo env PATH="${ROOT}/scripts/pacstrap-wrapper:${PATH}" CHOUTES_PACSTRAP_MARK="${mark}" \
  SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH}" CHOUTES_ISO_QUALITY="${QUALITY}" CHOUTES_ISO_VERSION="${ISO_VERSION}" \
  CHOUTES_PRODUCT_VERSION="${PRODUCT_VERSION}" mkarchiso -v -w "${WORK}/work" -o "${OUT}" "${PROFILE}"
sudo chown -R "$(id -u):$(id -g)" "${OUT}"
[[ -f "${mark}" ]] || die "mkarchiso did not use scripts/pacstrap-wrapper"

echo "==> Checking the image version"
iso_file="${OUT}/choutesos-${ISO_VERSION}-x86_64.iso"
[[ -f "${iso_file}" ]] || die "the image is not named after its version: ${iso_file} is missing"

echo "==> Checking the image file system"
mnt="$(mktemp -d)"
sudo mount -o loop,ro "${WORK}/work/iso/arch/x86_64/airootfs.sfs" "${mnt}"
verify_status=0
# /proc and /sys of the image must be empty directories.
for d in proc sys; do
  if [[ -n "$(sudo find "${mnt}/${d}" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ]]; then
    echo "error: /${d} in the image is not empty" >&2
    sudo umount "${mnt}"; rmdir "${mnt}"
    rm -f "${iso_file}"
    die "the image contains files of the build computer; it was deleted"
  fi
done
sudo test ! -e "${mnt}/var/lib/choutes-flatpak.tar.zst" || verify_status=1
if ! grep -x "VERSION_ID=${PRODUCT_VERSION}" "${mnt}/usr/lib/os-release" >/dev/null \
   || ! grep -x "BUILD_ID=${BUILD_ID}" "${mnt}/usr/lib/os-release" >/dev/null; then
  echo "error: os-release of the image does not say ChoutesOS ${PRODUCT_VERSION} with the build ID ${BUILD_ID}" >&2
  verify_status=1
fi
sudo test ! -e "${mnt}/etc/pacman.d/hooks/zz-choutes-image-version.hook" \
  || { echo "error: the image version hook was left in the image" >&2; verify_status=1; }
# The main Flatpak applications are on the medium, unpacked (the archive and its hook are gone).
sudo test ! -e "${mnt}/etc/pacman.d/hooks/50-choutes-flatpak.hook" \
  || { echo "error: the Flatpak unpack hook was left in the image" >&2; verify_status=1; }
while read -r id; do
  sudo test -d "${mnt}/var/lib/flatpak/app/${id}" || { echo "error: ${id} is not on the medium" >&2; verify_status=1; }
done < <(CHOUTES_BUNDLED_ONLY=1 python3 "${ROOT}/scripts/manifest.py" "${MANIFEST}" flatpaks | awk '{print $1}')
sudo umount "${mnt}"
rmdir "${mnt}"
(( verify_status == 0 )) || die "the image did not pass its checks (see the messages above)"

iso="${iso_file}"
for image in "vmlinuz-${KERNEL}" "initramfs-${KERNEL}.img" "vmlinuz-${KERNEL_LTS}" "initramfs-${KERNEL_LTS}.img"; do
  [[ -f "${WORK}/work/iso/arch/boot/x86_64/${image}" ]] || die "missing on the image: ${image}"
done
( cd "${OUT}" && sha256sum "$(basename "${iso}")" > "$(basename "${iso}").sha256" )
echo "==> Done"
ls -lh "${iso}"
cat "${iso}.sha256"
