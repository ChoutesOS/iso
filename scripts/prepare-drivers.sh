#!/usr/bin/env bash
# Collects the NVIDIA driver sets of the manifest for the installation medium.
#
# Usage (as root): scripts/prepare-drivers.sh MANIFEST PACMAN_CONF DBPATH PACKAGE_LIST DEST
#   PACMAN_CONF   pacman.conf of the image build
#   DBPATH        pacman database directory with synchronized repositories and an empty
#                 local database (prepared by build.sh)
#   PACKAGE_LIST  packages.x86_64 of the image
#   DEST          output directory; DEST/<set> receives the packages of each set
#
# Each set contains its packages and every dependency that the image does not contain,
# so the installer can install it with "pacman -U" without internet. Package files that
# are already in DEST are reused; files that are no longer needed are removed.
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }
[[ $# -eq 5 ]] || die "usage: $0 MANIFEST PACMAN_CONF DBPATH PACKAGE_LIST DEST"
(( EUID == 0 )) || die "run as root"
MANIFEST="$1"; CONF="$2"; DB="$3"; LIST="$4"; DEST="$5"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
pm() { pacman --config "${CONF}" --dbpath "${DB}" --noconfirm "$@"; }

mapfile -t image < <(grep -Ev '^\s*(#|$)' "${LIST}")
# Names of all packages that a list of targets installs, with dependencies. Only package
# names are kept; pacman may also print notes, for example about chosen providers.
closure() { pm -Sp --print-format '%n' "$@" | grep -E '^[A-Za-z0-9@._+-]+$' | sort -u; }
image_closure="$(closure "${image[@]}")" || die "could not resolve the package list of the image"

mkdir -p "${DEST}"
sets=()
while read -r name packages; do
  sets+=("${name}")
  read -ra top <<<"${packages}"
  echo "==> Driver set ${name}: ${top[*]}"
  set_closure="$(closure "${image[@]}" "${top[@]}")" || die "could not resolve the driver set ${name}"
  mapfile -t extra < <(comm -13 <(echo "${image_closure}") <(echo "${set_closure}"))
  declare -A in_set=()
  for pkg in "${extra[@]}"; do in_set["${pkg}"]=1; done
  for pkg in "${top[@]}"; do
    [[ -n "${in_set[${pkg}]:-}" ]] || die "${pkg} of ${name} is already part of the image"
  done
  unset in_set
  dir="${DEST}/${name}"
  mkdir -p "${dir}"

  # pacman downloads and verifies the packages of the remote repositories into the set.
  # Packages of the local file:// repositories are copied from their location.
  pm -Sw --nodeps --nodeps --cachedir "${dir}" "${extra[@]}" >/dev/null
  declare -A wanted=()
  while read -r url; do
    file="$(basename "${url}")"
    wanted["${file}"]=1
    if [[ ! -f "${dir}/${file}" ]]; then
      [[ "${url}" == file://* ]] || die "${file} was not downloaded"
      cp "${url#file://}" "${dir}/${file}"
    fi
  done < <(pm -Sp --nodeps --nodeps --print-format '%l' "${extra[@]}" | grep -E '^[a-z]+://')
  (( ${#wanted[@]} == ${#extra[@]} )) || die "the locations of the packages of ${name} are incomplete"

  # Remove older versions and other files left from earlier builds.
  for file in "${dir}"/*; do
    [[ -e "${file}" ]] || continue
    [[ -n "${wanted[$(basename "${file}")]:-}" ]] || rm -f "${file}"
  done
  echo "    ${#wanted[@]} packages, $(du -sh "${dir}" | cut -f1)"
  printf '    %s\n' "${extra[@]}"
  unset wanted
done < <(python3 "${HERE}/manifest.py" "${MANIFEST}" drivers)

# Remove sets that the manifest no longer lists.
declare -A keep=()
for name in "${sets[@]}"; do keep["${name}"]=1; done
for dir in "${DEST}"/*/; do
  [[ -d "${dir}" ]] || continue
  [[ -n "${keep[$(basename "${dir}")]:-}" ]] || rm -rf "${dir}"
done
