#!/usr/bin/env bash
# Builds the AUR packages of the manifest at their pinned versions and adds them to the
# local repository used by the image build. Run as a normal user, never as root.
#
# Usage: scripts/build-aur.sh [MANIFEST]
#
# Environment:
#   CHOUTES_LOCAL_REPO  Local repository directory (default: ~/choutes-work/localrepo/x86_64)
#   CHOUTES_AUR_DIR     Directory of the AUR checkouts (default: ~/choutes-work/parked-aur)
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }
(( EUID != 0 )) || die "do not run AUR builds as root"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MANIFEST="${1:-${ROOT}/profile/applications.yaml}"
REPO="${CHOUTES_LOCAL_REPO:-${HOME}/choutes-work/localrepo/x86_64}"
AUR="${CHOUTES_AUR_DIR:-${HOME}/choutes-work/parked-aur}"
LOCK="${REPO}/aur.lock"
mkdir -p "${REPO}" "${AUR}"

srcinfo_version() {
  awk -F' = ' '/^\tepoch = /{e=$2":"} /^\tpkgver = /{v=$2} /^\tpkgrel = /{r=$2} END{print e v "-" r}'
}

added=()
while read -r base version pkgs; do
  missing=0
  for p in ${pkgs}; do
    compgen -G "${REPO}/${p}-${version}-*.pkg.tar.zst" >/dev/null || missing=1
  done
  if (( missing == 0 )); then
    echo "==> ${base} ${version}: already built"
    continue
  fi
  echo "==> ${base} ${version}: building"
  dir="${AUR}/${base}"
  if [[ -d "${dir}/.git" ]]; then
    git -C "${dir}" fetch -q origin
  else
    git clone -q "https://aur.archlinux.org/${base}.git" "${dir}"
  fi
  commit=""
  for c in $(git -C "${dir}" log --format=%H origin/HEAD -- .SRCINFO); do
    if [[ "$(git -C "${dir}" show "${c}:.SRCINFO" | srcinfo_version)" == "${version}" ]]; then
      commit="${c}"; break
    fi
  done
  [[ -n "${commit}" ]] || die "${base}: version ${version} not found in the AUR history; update the manifest"
  git -C "${dir}" checkout -q --detach "${commit}"
  echo "    AUR commit ${commit}"
  grep -E '^\s*source(_x86_64)? = ' "${dir}/.SRCINFO" | sed 's/^/    /' || true
  # The signing keys the AUR recipe names (validpgpkeys): from the recipe's keys/pgp folder, else a keyserver.
  # If a key cannot be had, makepkg skips only the signature; the sources are still checked against the
  # sha256sums of this pinned AUR commit.
  pgp=()
  for key in $(sed -n 's/^\s*validpgpkeys = //p' "${dir}/.SRCINFO"); do
    gpg --batch --list-keys "${key}" >/dev/null 2>&1 && continue
    [[ -f "${dir}/keys/pgp/${key}.asc" ]] && gpg --batch --import "${dir}/keys/pgp/${key}.asc" >/dev/null 2>&1 && continue
    gpg --batch --keyserver hkps://keyserver.ubuntu.com --recv-keys "${key}" >/dev/null 2>&1 && continue
    gpg --batch --keyserver hkps://keys.openpgp.org --recv-keys "${key}" >/dev/null 2>&1 && continue
    echo "    warning: signing key ${key} not available; checking ${base} by its sha256sums only"
    pgp=(--skippgpcheck)
  done
  ( cd "${dir}" && makepkg --syncdeps --rmdeps --needed --noconfirm --cleanbuild --clean --force "${pgp[@]}" )
  for p in ${pkgs}; do
    mapfile -t found < <(compgen -G "${dir}/${p}-${version}-*.pkg.tar.zst" || true)
    [[ ${#found[@]} -gt 0 ]] || die "${base}: package ${p} ${version} was not produced"
    f="${found[0]}"
    cp "${f}" "${REPO}/"
    added+=("${REPO}/$(basename "${f}")")
  done
  sed -i "/^${base} /d" "${LOCK}" 2>/dev/null || true
  echo "${base} ${version} ${commit}" >> "${LOCK}"
done < <(python3 "${ROOT}/scripts/manifest.py" "${MANIFEST}" aur)

if (( ${#added[@]} )); then
  repo-add -n -R "${REPO}/choutes-local.db.tar.zst" "${added[@]}"
fi
echo "==> Local repository"
ls "${REPO}"
