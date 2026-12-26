#!/usr/bin/env bash
# Build the online ChoutesOS installation medium from the profile in this repository: a live system with the
# installer only (profile/live-packages.x86_64); the installer installs ChoutesOS from the internet (the
# packages of profile/applications.yaml). The medium has no version; the installed system gets it online.
#
# Usage: scripts/build.sh [--release]
#
# Environment:
#   CHOUTES_LOCAL_REPO  Directory of the local repository with packages that are not in the
#                         Arch repositories, named choutes-local.db (default: ../localrepo/x86_64)
#   CHOUTES_WORK        Work directory (default: ~/choutes-work/iso-build)
#   CHOUTES_UNSIGNED_TEST=1  Test image from packages built on this computer (not signed);
#                         only the build accepts them, the image itself keeps checking signatures.
#
# Requires: archiso, python-yaml, sudo, the ChoutesOS signing key in the pacman keyring (a ChoutesOS computer
# has it; otherwise scripts/trust-key.sh), and the local repository from scripts/build-aur.sh (build-iso.sh
# does all of it).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOCAL_REPO="${CHOUTES_LOCAL_REPO:-${ROOT}/../localrepo/x86_64}"
WORK="${CHOUTES_WORK:-${HOME}/choutes-work/iso-build}"
RELENG="/usr/share/archiso/configs/releng"
# The kernel of the image: the Arch Linux LTS kernel only, for the installer (also in the compatibility
# mode). The ChoutesOS kernel chosen in the installer is installed from the internet; linux-lts is
# not kept on the installed system. The names are the pkgbase of the kernel packages.
KERNEL="linux-lts"
KERNEL_LTS="linux-lts"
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
python3 -c 'import yaml' 2>/dev/null || die "python-yaml is not installed (sudo pacman -S python-yaml)"
MANIFEST="${ROOT}/profile/applications.yaml"
[[ -d "${RELENG}" ]] || die "archiso releng profile not found at ${RELENG}"
[[ -f "${LOCAL_REPO}/choutes-local.db" ]] || die "local repository not found: ${LOCAL_REPO}"
LOCAL_REPO="$(cd "${LOCAL_REPO}" && pwd)"

echo "==> Preparing the profile in ${PROFILE}"
# Mounts left behind by an interrupted build would be packed into the next image.
{ findmnt -rno TARGET | grep -F "${WORK}/work/" || true; } | sort -r | xargs -r -I{} sudo umount -l {}
sudo rm -rf --one-file-system "${WORK}/work" "${PROFILE}"
mkdir -p "${WORK}"
cp -a "${RELENG}" "${PROFILE}"

# Remove the parts of the stock profile that ChoutesOS replaces.
rm -rf "${PROFILE}/airootfs/etc/motd" \
       "${PROFILE}/airootfs/etc/systemd/network" \
       "${PROFILE}/airootfs/etc/ssh" \
       "${PROFILE}/airootfs/etc/systemd/system/getty@tty1.service.d" \
       "${PROFILE}/airootfs/root/.automated_script.sh" \
       "${PROFILE}/airootfs/root/.zlogin" \
       "${PROFILE}/airootfs/usr/local/bin/choose-mirror" \
       "${PROFILE}/airootfs/usr/local/bin/Installation_guide" \
       "${PROFILE}/airootfs/usr/local/bin/livecd-sound" \
       "${PROFILE}/efiboot" \
       "${PROFILE}/syslinux"
find "${PROFILE}/airootfs/etc/systemd/system" \( -name 'systemd-networkd*' -o -name 'iwd*' -o -name 'sshd*' \
  -o -name 'reflector*' -o -name 'choose-mirror*' -o -name 'livecd-*' -o -name 'cloud-*' -o -name 'hv_*' \) \
  -exec rm -rf {} + 2>/dev/null || true

cp -a "${ROOT}/profile/airootfs/." "${PROFILE}/airootfs/"
# No Flatpak applications on the online medium (the installer gets them from Flathub).
rm -f "${PROFILE}/airootfs/etc/pacman.d/hooks/50-choutes-flatpak.hook"
# The live system: the installer and its tools only.
cp "${ROOT}/profile/live-packages.x86_64" "${PROFILE}/packages.x86_64"
# What the installer installs from the internet: every package of ChoutesOS that is in a repository; the AUR
# packages that the live system does not have come on the medium (/opt/choutes-local).
aur="$(python3 "${ROOT}/scripts/manifest.py" "${MANIFEST}" aur | cut -d' ' -f3-| tr ' ' '\n')"
install -d "${PROFILE}/airootfs/usr/share/choutes" "${PROFILE}/airootfs/opt/choutes-local"
# (choutes-calamares-config: the live system has the newer online one, which the installer removes anyway.)
python3 "${ROOT}/scripts/manifest.py" "${MANIFEST}" packages | grep -v -x -F -f <(echo "${aur}"; echo choutes-calamares-config) \
  > "${PROFILE}/airootfs/usr/share/choutes/install-packages.txt"
for name in ${aur}; do
  grep -qx "${name}" "${PROFILE}/packages.x86_64" && continue
  f="$(ls "${LOCAL_REPO}/${name}"-[0-9]*.pkg.tar.zst 2>/dev/null | sort -V | tail -n 1)"
  [[ -n "${f}" ]] || die "${name} is not in the local repository ${LOCAL_REPO} (run scripts/build-aur.sh)"
  cp "${f}" "${PROFILE}/airootfs/opt/choutes-local/"
done
# OCR data in English (something needs one language of tesseract; pacman would pick Afrikaans).
grep -qx 'tesseract-data-eng' "${PROFILE}/packages.x86_64" || echo tesseract-data-eng >> "${PROFILE}/packages.x86_64"
install -Dm644 /dev/null "${PROFILE}/airootfs/usr/share/choutes/applications.json"
python3 "${ROOT}/scripts/manifest.py" "${MANIFEST}" json > "${PROFILE}/airootfs/usr/share/choutes/applications.json"
cp "${ROOT}/profile/profiledef.sh" "${PROFILE}/profiledef.sh"
siglevel=""
[[ "${CHOUTES_UNSIGNED_TEST:-0}" == 1 ]] && siglevel="SigLevel = Optional TrustAll\n"
sed -e "s|@LOCALREPO@|${LOCAL_REPO}|g" -e "s|@PKGSIGLEVEL@|${siglevel}|" \
  "${ROOT}/profile/pacman.conf" > "${PROFILE}/pacman.conf"
grep -q '@' "${PROFILE}/pacman.conf" && die "placeholders left in ${PROFILE}/pacman.conf"
# The Arch repositories at the fixed date of ChoutesOS (the same packages as installed systems).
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

# Kernels: boot the Arch Linux LTS kernel.
for file in "${PROFILE}"/grub/*.cfg; do
  [[ -f "${file}" ]] || continue
  sed -i -E -e "s#/vmlinuz-linux([[:space:]]|\$)#/vmlinuz-${KERNEL}\1#g" \
            -e "s#/initramfs-linux\.img#/initramfs-${KERNEL}.img#g" "${file}"
done
# The boot menu of the medium is GRUB, on UEFI computers (uefi.grub in profiledef.sh) and on BIOS computers
# (bios.grub, scripts/mkarchiso-bios-grub.sh): one menu, boot/grub/grub.cfg.
grubcfg="${PROFILE}/grub/grub.cfg"
grep -q "vmlinuz-${KERNEL}" "${grubcfg}" || die "could not set the kernel in ${grubcfg}"

# Compatibility mode: basic graphics (no kernel mode setting), for computers or graphics cards that do
# not show the installer.
# GRUB: "Install ChoutesOS" and the compatibility mode in place of the stock entry; no speech entry and no
# start tune; the menu is shown for 10 seconds.
for cfg in "${PROFILE}"/grub/*.cfg; do
  [[ -f "${cfg}" ]] || continue
  python3 - "${cfg}" "${KERNEL}" "${KERNEL_LTS}" <<'PY' || die "could not prepare the GRUB menu of the medium (${cfg})"
import re
import sys

path, kernel, kernel_lts = sys.argv[1:4]
lines = open(path, encoding="utf-8").read().split("\n")
out, i, main_done = [], 0, False
title = re.compile(r"""^(\s*menuentry\s+)(["'])(.*?)\2""")
while i < len(lines):
    line = lines[i]
    if line.strip().startswith("play "):
        i += 1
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
        continue
    if main_done:
        out.extend(block)
        continue
    main_done = True
    main = list(block)
    main[0] = title.sub(r'\1"Install ChoutesOS"', main[0], count=1)
    compat = list(block)
    compat[0] = title.sub(r'\1"Install ChoutesOS (compatibility mode, basic graphics)"', compat[0], count=1)
    compat[0] = re.sub(r"--id\s+(['\"]?)[^\s'\"]+\1", "--id 'choutesos-compatibility'", compat[0])
    compat[0] = re.sub(r"\s--hotkey\s+\S+", "", compat[0])
    compat = [l.replace(f"vmlinuz-{kernel}", f"vmlinuz-{kernel_lts}").replace(f"initramfs-{kernel}.img", f"initramfs-{kernel_lts}.img")
              for l in compat]
    compat = [l.rstrip() + " nomodeset" if l.strip().startswith("linux ") else l for l in compat]
    out.extend(main + compat)
if not main_done:
    sys.exit(f"no install entry in {path}")
open(path, "w", encoding="utf-8").write("\n".join(out))
PY
done
grep -q '"Install ChoutesOS (compatibility mode, basic graphics)"' "${grubcfg}" \
  || die "could not create the compatibility boot entry"

# Boot menu branding and boot splash; no kernel or udev messages before the splash. copytoram=n: the
# medium stays mounted (the installer reads the system image and the kernel from it; with the image
# copied to memory, archiso unmounts the medium).
{ grep -rl "Arch Linux" "${PROFILE}/grub" 2>/dev/null || true; } \
  | xargs -r sed -i -e 's/Arch Linux install medium/ChoutesOS/g' -e 's/Arch Linux/ChoutesOS/g'
for file in "${PROFILE}"/grub/*.cfg; do
  [[ -f "${file}" ]] || continue
  sed -i -E '/archisobasedir/{/ splash/!s/$/ quiet splash loglevel=3 rd.udev.log_level=3 vt.global_cursor_default=0/}' "${file}"
  sed -i -E '/archisobasedir/{/ copytoram=/!s/$/ copytoram=n/}' "${file}"
  # Old AMD graphics (GCN 1.0 and 1.1: Radeon HD 7000, R5 340X, R7 240, R9 270 and others) use the
  # amdgpu driver, as with kernel 6.19 and newer: with the radeon driver of the LTS kernel the
  # picture of KDE Plasma was garbled on some of them (pack 229). Not in compatibility mode.
  sed -i -E '/archisobasedir/{/ nomodeset/!{/ amdgpu\.si_support=/!s/$/ radeon.si_support=0 amdgpu.si_support=1 radeon.cik_support=0 amdgpu.cik_support=1/}}' "${file}"
done
grep -q 'amdgpu.si_support=1' "${grubcfg}" || die "could not set the amdgpu driver for old AMD graphics in ${grubcfg}"
grep -q 'copytoram=n' "${grubcfg}" || die "could not keep the medium mounted (copytoram=n) in ${grubcfg}"
grep -q '"Install ChoutesOS"' "${grubcfg}" || die "the GRUB menu of the medium has no Install ChoutesOS entry"
grep -q "'uefi.grub'" "${PROFILE}/profiledef.sh" || die "the medium does not use GRUB for UEFI"
grep -q "'bios.grub'" "${PROFILE}/profiledef.sh" || die "the medium does not use GRUB for BIOS"
! grep -q "syslinux" "${PROFILE}/profiledef.sh" || die "the medium still uses SYSLINUX"
! grep -q "systemd-boot" "${PROFILE}/profiledef.sh" || die "the medium still uses systemd-boot"
[[ ! -e "${PROFILE}/efiboot" ]] || die "the medium still has the systemd-boot menu (efiboot)"
[[ ! -e "${PROFILE}/syslinux" ]] || die "the medium still has the SYSLINUX menu"
initcpio="${PROFILE}/airootfs/etc/mkinitcpio.conf.d/archiso.conf"
sed -i -E '/^HOOKS=/ s/\budev\b/udev plymouth/' "${initcpio}"
grep -q 'plymouth' "${initcpio}" || die "could not add the plymouth hook to ${initcpio}"
# Network boot hooks are not used and need packages that are not installed.
sed -i -E 's/ archiso_pxe_(common|nbd|http|nfs)//g' "${initcpio}"

# The boot menu is shown for 10 seconds: install, or compatibility mode. GRUB also offers
# Restart and Shut Down, in the ChoutesOS colours: white text and a violet selection.
for f in "${PROFILE}"/grub/*.cfg; do
  [[ -f "${f}" ]] || continue
  grep -q "menu_color_highlight" "${f}" && continue
  { printf 'set menu_color_normal=light-gray/black\nset menu_color_highlight=white/magenta\nset color_normal=light-gray/black\n'; cat "${f}"; } > "${f}.new" && mv "${f}.new" "${f}"
done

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

mkdir -p "${OUT}"
SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-$(date +%s)}"
rm -f "${OUT}"/choutesos-*x86_64.iso*

echo "==> Building the ISO (${QUALITY} compression)"
# Packages of the ChoutesOS repository are rebuilt with the same version; a cached copy of an
# earlier build would fail the checksum check. Remove the cached copy of every one of them.
sudo rm -f "${CACHE}"/choutes-*.pkg.tar.zst*
# mkarchiso runs pacstrap through scripts/pacstrap-wrapper, which stops programs that a package
# left running in the new root and removes mounts left there, so that the image never
# contains the /proc of this computer.
mark="${WORK}/pacstrap-wrapper.used"
sudo rm -f "${mark}"
# mkarchiso with the boot mode bios.grub (GRUB for BIOS computers, scripts/mkarchiso-bios-grub.sh), added
# before the command line of a copy of it.
mkarchiso_src="$(command -v mkarchiso)"
for fn in _make_common_bootmode_grub_cfg _add_common_xorrisofs_options_uefi _run_once _msg_info _msg_error; do
  grep -q "^${fn}()" "${mkarchiso_src}" || die "this archiso has no ${fn}: update scripts/mkarchiso-bios-grub.sh"
done
grep -q '^while getopts' "${mkarchiso_src}" || die "this archiso has no command line: update scripts/mkarchiso-bios-grub.sh"
MKARCHISO="${WORK}/mkarchiso"
awk -v f="${ROOT}/scripts/mkarchiso-bios-grub.sh" \
  '/^while getopts/ && !done { while ((getline l < f) > 0) print l; print ""; done = 1 } { print }' \
  "${mkarchiso_src}" > "${MKARCHISO}"
chmod 755 "${MKARCHISO}"
bash -O extglob -n "${MKARCHISO}" && grep -q '^_make_bootmode_bios.grub()' "${MKARCHISO}" \
  || die "could not add GRUB for BIOS to mkarchiso"
sudo env PATH="${ROOT}/scripts/pacstrap-wrapper:${PATH}" CHOUTES_PACSTRAP_MARK="${mark}" \
  SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH}" CHOUTES_ISO_QUALITY="${QUALITY}" "${MKARCHISO}" -v -w "${WORK}/work" -o "${OUT}" "${PROFILE}"
sudo chown -R "$(id -u):$(id -g)" "${OUT}"
[[ -f "${mark}" ]] || die "mkarchiso did not use scripts/pacstrap-wrapper"

# No version in the name of the medium.
built="$(ls -t "${OUT}"/choutesos-*-x86_64.iso 2>/dev/null | head -n 1)"
[[ -n "${built}" ]] || die "mkarchiso made no image"
iso_file="${OUT}/choutesos-x86_64.iso"
mv -f "${built}" "${iso_file}"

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
# The online medium: the installer's package list, no version, no system release.
sudo test -s "${mnt}/usr/share/choutes/install-packages.txt" \
  || { echo "error: the package list for the installer is missing" >&2; verify_status=1; }
if grep -q '^VERSION_ID=' "${mnt}/usr/lib/os-release" 2>/dev/null && grep -q 'ChoutesOS\|ChoutesOS' "${mnt}/usr/lib/os-release"; then
  echo "error: the medium has a ChoutesOS version" >&2; verify_status=1
fi
sudo test -f "${mnt}/etc/calamares/settings.conf" || { echo "error: the installer is missing" >&2; verify_status=1; }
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
