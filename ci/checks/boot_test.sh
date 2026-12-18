#!/usr/bin/env bash
# Pack 309: the private image starts in QEMU (UEFI with GRUB since pack 320, KVM, 4 GB, no window) and pictures of the screen are
# taken at 20, 45, 75, 110 and 150 seconds through the QEMU monitor. Nothing is installed; the virtual
# machine is stopped afterwards. boot_test.sh ISO OUTDIR
set -uo pipefail
ISO="$1"; OUT="$2"
[ -e /dev/kvm ] || { echo "skip  no KVM on this computer: no start test"; exit 3; }
CODE=""; VARS=""
for dir in /usr/share/edk2/x64 /usr/share/edk2-ovmf/x64 /usr/share/OVMF; do
    for name in OVMF_CODE.4m.fd OVMF_CODE.fd; do [ -f "$dir/$name" ] && { CODE="$dir/$name"; VARS="$dir/${name/CODE/VARS}"; break 2; }; done
done
[ -n "$CODE" ] && [ -f "$VARS" ] || { echo "skip  the UEFI firmware (edk2-ovmf) is not installed: no start test"; exit 3; }
T="$(mktemp -d)"; cp "$VARS" "$T/vars.fd"
qemu-system-x86_64 -enable-kvm -cpu host -smp 4 -m 4096 -machine q35 \
    -drive if=pflash,format=raw,readonly=on,file="$CODE" -drive if=pflash,format=raw,file="$T/vars.fd" \
    -cdrom "$ISO" -boot d -vga virtio -display none -monitor unix:"$T/mon",server,nowait \
    -nic user,model=virtio-net-pci >"$OUT/qemu.log" 2>&1 &
Q=$!
shot() {   # shot NAME: a picture of the screen through the monitor socket
    python3 -I - "$T/mon" "$T/$1.ppm" <<'PY'
import socket, sys, time
s = socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); s.settimeout(5)
time.sleep(0.3); s.recv(4096)
s.sendall(f"screendump {sys.argv[2]}\n".encode()); time.sleep(1.5); s.close()
PY
    [ -s "$T/$1.ppm" ] && magick "$T/$1.ppm" "$OUT/$1.png" && echo "ok    picture $1"
}
sleep 2
kill -0 $Q 2>/dev/null || { echo "FAIL  QEMU did not start:"; tail -n 5 "$OUT/qemu.log"; exit 1; }
last=0
for t in 6 20 45 75 110 150; do
    sleep $((t - last)); last=$t
    kill -0 $Q 2>/dev/null || { echo "FAIL  the virtual machine stopped after ${t} s"; break; }
    shot "boot-${t}s"
done
kill $Q 2>/dev/null; wait $Q 2>/dev/null
# Pack 320: the boot menu on a BIOS computer too (SYSLINUX; archiso has no GRUB mode for BIOS).
rm -f "$T/mon"
qemu-system-x86_64 -enable-kvm -cpu host -smp 2 -m 2048 -machine q35 -cdrom "$ISO" -boot d -vga virtio \
    -display none -monitor unix:"$T/mon",server,nowait -nic none >"$OUT/qemu-bios.log" 2>&1 &
Q=$!
sleep 8
kill -0 $Q 2>/dev/null && shot "bios-menu-8s"
kill $Q 2>/dev/null; wait $Q 2>/dev/null
rm -rf "$T"
exit 0
