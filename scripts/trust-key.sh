#!/usr/bin/env bash
# Adds the ChoutesOS package signing key to the pacman keyring of this computer, so that the
# ISO build can verify the signed ChoutesOS repository. Run once before the first build.
#
# Usage: scripts/trust-key.sh [path to choutesos-keyring directory]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIR="${1:-${ROOT}/../choutes-pkgs/packages/choutesos-keyring}"
[[ -f "${DIR}/choutesos.gpg" && -f "${DIR}/choutesos-trusted" ]] || { echo "error: keyring files not found in ${DIR}" >&2; exit 1; }

FPR="$(cut -d: -f1 "${DIR}/choutesos-trusted" | head -1)"
sudo pacman-key --add "${DIR}/choutesos.gpg"
sudo pacman-key --lsign-key "${FPR}"
echo "Trusted ChoutesOS signing key ${FPR}"
