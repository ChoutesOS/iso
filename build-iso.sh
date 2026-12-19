#!/usr/bin/env bash
# The ChoutesOS 27 image on this computer, in one command (the same steps as the GitHub check):
#   bash build-iso.sh
# Packages from GitHub (branch choutesos-next), their checks, the kernel and NVIDIA drivers from the published
# ChoutesOS repository, the AUR packages, the image (asks for your password: sudo) and a start test in QEMU.
# Nothing is installed on this computer; a missing tool stops the run with the pacman line to install it.
# Results: ~/choutes-work/build-27/out (the image, its SHA-256, test pictures and logs).
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "Run it as your user, not with sudo (it asks for the password itself)."; exit 1; }
here="$(cd "$(dirname "$0")" && pwd)"
base="${CHOUTES_WORK:-$HOME/choutes-work}/build-27"
mkdir -p "$base/work" "$base/out"
CHOUTES_IMAGE=yes exec bash "$here/ci/build-all.sh" "$here" "$base/work" "$base/out"
