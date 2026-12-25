#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="choutesos"
iso_label="CHOUTES_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="ChoutesOS <https://choutes.com>"
iso_application="ChoutesOS Live and Installation Medium"
# The online medium has no version: scripts/build.sh names it choutesos-x86_64.iso (mkarchiso needs a value here).
iso_version="online"
install_dir="arch"
buildmodes=('iso')
# GRUB for UEFI computers; SYSLINUX for BIOS computers (archiso has no GRUB boot mode for BIOS).
bootmodes=('bios.syslinux'
           'uefi.grub')
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
if [[ "${CHOUTES_ISO_QUALITY:-fast}" == "release" ]]; then
  airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '19' '-b' '1M')
else
  airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '12' '-b' '1M')
fi
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/root"]="0:0:750"
  ["/root/.gnupg"]="0:0:700"
  ["/root/.config"]="0:0:755"
  ["/root/.config/gtk-3.0"]="0:0:755"
  ["/root/.config/gtk-3.0/settings.ini"]="0:0:644"
  ["/root/.config/gtk-3.0/gtk.css"]="0:0:644"
  ["/usr/local/bin/choutes-live-setup"]="0:0:755"
  ["/usr/local/bin/choutes-install"]="0:0:755"
  ["/usr/local/bin/choutes-wifi-join"]="0:0:755"
  ["/usr/local/bin/choutes-medium"]="0:0:755"
  ["/usr/local/bin/choutes-installer-session"]="0:0:755"
  ["/usr/local/bin/choutes-remove-medium"]="0:0:755"
  ["/usr/local/bin/choutes-live-shell"]="0:0:755"
)
