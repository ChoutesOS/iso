#!/usr/bin/env bash
# Adds the Choutes Project package signing key to the pacman keyring of this computer, so that the
# ISO build can verify the signed Choutes Project repository. Run once before the first build.
#
# Usage: scripts/trust-key.sh [path to choutesos-keyring directory]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIR="${1:-${ROOT}/../choutes-pkgs/packages/choutesos-keyring}"
[[ -f "${DIR}/choutes.gpg" && -f "${DIR}/choutes-trusted" ]] || { echo "error: keyring files not found in ${DIR}" >&2; exit 1; }

FPR="$(cut -d: -f1 "${DIR}/choutes-trusted" | head -1)"
sudo pacman-key --add "${DIR}/choutes.gpg"
sudo pacman-key --lsign-key "${FPR}"
echo "Trusted Choutes Project signing key ${FPR}"
