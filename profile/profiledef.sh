#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="choutesos"
iso_label="CHOUTESOS_$(printf '%s' "${CHOUTES_PRODUCT_VERSION:-TEST}" | tr . _)"
iso_publisher="Choutes Project (developer of ChoutesOS) <https://choutes.com>"
iso_application="ChoutesOS Live and Installation Medium"
# Pack 320: choutesos-<version>-private-test-<build date>-x86_64.iso (directive §1.4, §30.5, §37.3):
# the public version (27) and the build ID of the private test image, given by scripts/build.sh.
iso_version="${CHOUTES_ISO_VERSION:-private-test-$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m%d)}"
install_dir="arch"
buildmodes=('iso')
# GRUB for UEFI (directive §28.2, §33.2); archiso has no GRUB mode for BIOS, so BIOS keeps SYSLINUX.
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
