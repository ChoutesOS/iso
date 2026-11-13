#!/usr/bin/env bash
# Prepares the Flatpak system installation that is bundled in the Choutes Project image.
#
# Usage (as root): scripts/prepare-flatpaks.sh MANIFEST ROOT LOCKFILE
#
# The installation is kept in ROOT/var/lib/flatpak between builds; each run installs or
# updates the applications of the manifest, installs their runtimes and extensions,
# removes what the manifest no longer lists, verifies the OSTree repository, and writes
# the exact refs and commits to LOCKFILE. The build script copies the result into the
# image, and the installer copies it with the rest of the system, so the installed
# system has the applications without downloading anything.
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }
[[ $# -eq 3 ]] || die "usage: $0 MANIFEST ROOT LOCKFILE"
(( EUID == 0 )) || die "run as root"
MANIFEST="$1"; ROOT="$2"; LOCK="$3"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
manifest() { python3 "${HERE}/manifest.py" "${MANIFEST}" "$1"; }
for tool in flatpak ostree python3; do command -v "${tool}" >/dev/null || die "${tool} is not installed"; done

export FLATPAK_SYSTEM_DIR="${ROOT}/var/lib/flatpak"
mkdir -p "${FLATPAK_SYSTEM_DIR}"
fp() { flatpak --system "$@"; }

echo "==> Flatpak installation: ${FLATPAK_SYSTEM_DIR}"
fp config --set languages "$(manifest languages)"
while read -r name url; do
  fp remote-add --if-not-exists "${name}" "${url}"
done < <(manifest remotes)

echo "==> Applications"
wanted=()
while read -r id branch source; do
  wanted+=("${id}")
  if [[ "${source}" == https://* ]]; then
    if fp info "${id}" >/dev/null 2>&1; then
      fp update -y --noninteractive "${id}"
    else
      fp install -y --noninteractive --from "${source}"
    fi
  else
    fp install -y --noninteractive --or-update "${source}" "app/${id}/x86_64/${branch}"
  fi
done < <(manifest flatpaks)

echo "==> Extensions"
while read -r id branch remote; do
  if [[ "${branch}" == match-runtime ]]; then
    # Every freedesktop runtime version in use, including the bases of GNOME and KDE runtimes.
    mapfile -t branches < <(fp list --runtime --columns=application,branch \
      | awk '$1=="org.freedesktop.Platform" || $1=="org.freedesktop.Platform.GL.default" {print $2}' \
      | grep -E '^[0-9]+\.[0-9]+$' | sort -u)
    (( ${#branches[@]} )) || die "no freedesktop runtime found for ${id}"
  else
    branches=("${branch}")
  fi
  for b in "${branches[@]}"; do
    fp install -y --noninteractive --or-update "${remote}" "runtime/${id}/x86_64/${b}"
  done
done < <(manifest extensions)

echo "==> Removing applications that are no longer in the manifest"
declare -A keep=()
for id in "${wanted[@]}"; do keep["${id}"]=1; done
mapfile -t installed < <(fp list --app --columns=application)
for app in "${installed[@]}"; do
  [[ -z "${app}" || -n "${keep[${app}]:-}" ]] && continue
  fp uninstall -y --noninteractive "${app}"
done
fp uninstall -y --noninteractive --unused || true
# Remotes that the manifest no longer uses (for example the remote of a removed flatpakref).
mapfile -t wanted_remotes < <(manifest remotes | awk '{print $1}')
mapfile -t remotes < <(fp remotes --columns=name)
for remote in "${remotes[@]}"; do
  [[ -z "${remote}" ]] && continue
  printf '%s\n' "${wanted_remotes[@]}" | grep -qx "${remote}" && continue
  if [[ -z "$(fp list --all --columns=origin | grep -x "${remote}" || true)" ]]; then
    fp remote-delete "${remote}"
  fi
done

echo "==> Verifying"
for id in "${wanted[@]}"; do
  fp info "${id}" >/dev/null || die "missing application: ${id}"
  runtime="$(fp info --show-runtime "${id}")"
  fp info "${runtime}" >/dev/null || die "missing runtime ${runtime} for ${id}"
done
runtimes="$(fp list --runtime --columns=application)"
while read -r id branch remote; do
  grep -qx "${id}" <<<"${runtimes}" || die "missing extension: ${id}"
done < <(manifest extensions)
# The installation is copied to another path, so links must not point to this one.
if [[ -n "$(find "${FLATPAK_SYSTEM_DIR}" -type l -lname "${ROOT}*" -print -quit)" ]]; then
  die "the Flatpak installation contains links to ${ROOT}"
fi
ostree fsck --repo="${FLATPAK_SYSTEM_DIR}/repo" --quiet
rm -rf "${FLATPAK_SYSTEM_DIR}/repo/tmp/"* "${FLATPAK_SYSTEM_DIR}/.removed"

echo "==> Lock file: ${LOCK}"
{
  echo "# Choutes Project bundled Flatpak installation, $(date -u +%Y-%m-%dT%H:%MZ)"
  echo "# ref | origin | commit | installed size"
  fp list --all --columns=ref,origin,active,size | sed 's/\t/ | /g'
} > "${LOCK}"
cat "${LOCK}"
du -sh "${FLATPAK_SYSTEM_DIR}"
