#!/usr/bin/env bash
# The online ChoutesOS installation medium on this computer, in one command:
#   bash build-iso.sh            (bash build-iso.sh --release: smaller, slower compression)
# 1. checks the tools (nothing is installed: a missing tool stops with the pacman line to install it),
# 2. builds the AUR packages of the medium (calamares, ckbcomp, Helium, paru) into the local repository,
# 3. builds the installer (installer-pkg: branch online of ChoutesOS/installer) into the same repository,
# 4. builds the medium (scripts/build.sh; asks for your password: sudo).
# Result: ~/choutes-work/iso-online/out/choutesos-x86_64.iso and its .sha256 (no version in the name).
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "Run it as your user, not with sudo (it asks for the password itself)."; exit 1; }
here="$(cd "$(dirname "$0")" && pwd)"
base="${CHOUTES_WORK_BASE:-$HOME/choutes-work}"
repo="${base}/localrepo/x86_64"
die() { echo "STOP: $*" >&2; exit 1; }

echo "==> 1. Tools"
miss="$(pacman -T archiso grub base-devel git python-yaml squashfs-tools 2>/dev/null | tr '\n' ' ')" || true
[ -z "${miss}" ] || die "install them, then run again:  sudo pacman -S --needed ${miss}"
pacman-key --list-keys admin@choutes.com >/dev/null 2>&1 || sudo pacman-key --list-keys admin@choutes.com >/dev/null 2>&1 \
  || die "the ChoutesOS signing key is not in the pacman keyring (sudo pacman -S choutes-keyring)"

echo "==> 2. AUR packages of the medium"
CHOUTES_LOCAL_REPO="${repo}" bash "${here}/scripts/build-aur.sh" "${here}/profile/applications.yaml"

echo "==> 3. The installer (online)"
ver="$(sed -n 's/^pkgver=//p' "${here}/installer-pkg/PKGBUILD")-$(sed -n 's/^pkgrel=//p' "${here}/installer-pkg/PKGBUILD")"
if ! compgen -G "${repo}/choutes-calamares-config-${ver}-any.pkg.tar.zst" >/dev/null; then
  b="${base}/installer-build"; rm -rf "${b}"; mkdir -p "${b}"; cp "${here}/installer-pkg/PKGBUILD" "${b}/"
  ( cd "${b}" && makepkg --cleanbuild --clean --force --noconfirm )
  cp "${b}"/choutes-calamares-config-"${ver}"-any.pkg.tar.zst "${repo}/"
  repo-add -n -R "${repo}/choutes-local.db.tar.zst" "${repo}/choutes-calamares-config-${ver}-any.pkg.tar.zst"
fi
echo "    choutes-calamares-config ${ver}"

echo "==> 4. The medium"
CHOUTES_LOCAL_REPO="${repo}" CHOUTES_WORK="${base}/iso-online" bash "${here}/scripts/build.sh" "$@"
echo "==> Done: ${base}/iso-online/out/choutesos-x86_64.iso"
