#!/usr/bin/env bash
# Boot an ISO in QEMU/KVM, in UEFI or BIOS mode.
#
# Usage: scripts/qemu.sh --uefi|--bios [--disk FILE] [--ram MiB] [--offline] [ISO]
#
# With --disk, a virtual disk of 40 GiB is created if it does not exist, so that the
# installer can be tested. Without an ISO, the virtual disk is booted (to test an
# installed system). In UEFI mode with --disk, the firmware settings are kept next to
# the disk. --offline starts the machine without a network card, to test offline
# installation. Set QEMU_GL=1 to use host OpenGL acceleration.
set -euo pipefail

MODE=""
DISK=""
RAM=6144
ISO=""
NET=1
while (( $# )); do
  case "$1" in
    --uefi) MODE=uefi ;;
    --bios) MODE=bios ;;
    --disk) DISK="$2"; shift ;;
    --ram) RAM="$2"; shift ;;
    --offline) NET=0 ;;
    -*) echo "unknown option: $1" >&2; exit 2 ;;
    *) ISO="$1" ;;
  esac
  shift
done
[[ -n "${MODE}" && ( -f "${ISO}" || -n "${DISK}" ) ]] || { echo "usage: $0 --uefi|--bios [--disk FILE] [--ram MiB] [--offline] [ISO]" >&2; exit 2; }

args=(-enable-kvm -cpu host -smp 4 -m "${RAM}"
      -device qemu-xhci -device usb-tablet -device usb-kbd)
if (( NET )); then
  args+=(-device virtio-net-pci,netdev=net0 -netdev user,id=net0)
else
  args+=(-nic none)
fi
if [[ -n "${ISO}" ]]; then
  args+=(-boot d -cdrom "${ISO}")
else
  args+=(-boot c)
fi

if [[ "${QEMU_GL:-0}" == "1" ]]; then
  args+=(-device virtio-vga-gl -display gtk,gl=on)
else
  args+=(-device virtio-vga -display gtk)
fi

if [[ -n "${DISK}" ]]; then
  [[ -f "${DISK}" ]] || qemu-img create -f qcow2 "${DISK}" 40G
  args+=(-drive "file=${DISK},if=virtio,format=qcow2")
fi

if [[ "${MODE}" == uefi ]]; then
  code=""
  vars_template=""
  for dir in /usr/share/edk2/x64 /usr/share/edk2-ovmf/x64 /usr/share/OVMF; do
    for name in OVMF_CODE.4m.fd OVMF_CODE.fd; do
      [[ -f "${dir}/${name}" ]] && code="${dir}/${name}" && break 2
    done
  done
  for dir in /usr/share/edk2/x64 /usr/share/edk2-ovmf/x64 /usr/share/OVMF; do
    for name in OVMF_VARS.4m.fd OVMF_VARS.fd; do
      [[ -f "${dir}/${name}" ]] && vars_template="${dir}/${name}" && break 2
    done
  done
  [[ -n "${code}" && -n "${vars_template}" ]] || { echo "error: OVMF firmware not found (install edk2-ovmf)" >&2; exit 1; }
  if [[ -n "${DISK}" ]]; then
    vars="${DISK}.vars.fd"
    [[ -f "${vars}" ]] || cp "${vars_template}" "${vars}"
  else
    vars="$(mktemp --suffix=.fd)"
    trap 'rm -f "${vars}"' EXIT
    cp "${vars_template}" "${vars}"
  fi
  args+=(-drive "if=pflash,format=raw,readonly=on,file=${code}" -drive "if=pflash,format=raw,file=${vars}")
fi

exec qemu-system-x86_64 "${args[@]}"
