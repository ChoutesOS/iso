#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="choutes-project"
iso_label="CHOUTES_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="Choutes Project <https://choutes.com>"
iso_application="Choutes Project Live and Installation Medium"
# The version and the channel: choutes-project-2026.11.13-stable-x86_64.iso
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)-stable"
install_dir="arch"
buildmodes=('iso')
bootmodes=('bios.syslinux'
           'uefi.systemd-boot')
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
if [[ "${CHOUTESOS_ISO_QUALITY:-fast}" == "release" ]]; then
  airootfs_image_tool_options=('-comp' 'xz' '-Xbcj' 'x86' '-b' '1M' '-Xdict-size' '1M')
else
  airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '12' '-b' '1M')
fi
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/root"]="0:0:750"
  ["/root/.gnupg"]="0:0:700"
  ["/usr/local/bin/choutesos-live-setup"]="0:0:755"
  ["/usr/local/bin/choutesos-install"]="0:0:755"
  ["/usr/local/bin/choutesos-installer-session"]="0:0:755"
  ["/usr/local/bin/choutesos-remove-medium"]="0:0:755"
)
