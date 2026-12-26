# shellcheck shell=bash
# GRUB for BIOS computers: the boot mode bios.grub, added to a copy of mkarchiso by scripts/build.sh
# (archiso itself has GRUB only for UEFI). It uses the same GRUB menu as UEFI (boot/grub/grub.cfg on the
# medium) and the same search for the medium as archiso's UEFI GRUB (grub-embed.cfg):
#   - boot/grub/i386-pc/eltorito.img: the El Torito boot image for BIOS (DVD and USB),
#   - boot/grub/i386-pc/*.mod: the GRUB modules that the menu loads,
#   - the GRUB hybrid MBR (boot_hybrid.img), so a USB stick written with dd starts on BIOS too.
# Layout as in the GRUB and xorriso documentation for hybrid images: El Torito for BIOS first, then the
# EFI system partition of uefi.grub, appended as a GPT partition.

_validate_requirements_bootmode_bios.grub() {
    if [[ "${arch}" != 'x86_64' ]]; then
        (( validation_error=validation_error+1 ))
        _msg_error "Validating '${bootmode}': only x86_64 is supported!" 0
    fi
    if [[ ! -e /usr/lib/grub/i386-pc/boot_hybrid.img || ! -e /usr/lib/grub/i386-pc/cdboot.img ]]; then
        (( validation_error=validation_error+1 ))
        _msg_error "Validating '${bootmode}': GRUB for BIOS (/usr/lib/grub/i386-pc) is not installed. Install 'grub'!" 0
    fi
    if ! command -v grub-mkimage &>/dev/null; then
        (( validation_error=validation_error+1 ))
        _msg_error "Validating '${bootmode}': grub-mkimage is not available on this host. Install 'grub'!" 0
    fi
    if [[ ! " ${bootmodes[*]} " =~ ' uefi.grub ' ]]; then
        (( validation_error=validation_error+1 ))
        _msg_error "Validating '${bootmode}': it is meant to be used with the 'uefi.grub' boot mode!" 0
    fi
    if [[ " ${bootmodes[*]} " =~ ' bios.syslinux ' ]]; then
        (( validation_error=validation_error+1 ))
        _msg_error "Validating '${bootmode}': cannot be used with the 'bios.syslinux' boot mode!" 0
    fi
}

_make_bootmode_bios.grub() {
    local grub_bios=/usr/lib/grub/i386-pc

    _msg_info "Setting up GRUB for BIOS booting..."
    _run_once _make_common_bootmode_grub_cfg

    # The configuration inside the El Torito image. GRUB for BIOS runs it with its rescue parser (plain
    # commands only, no "if"): find the medium by its search file, as archiso's UEFI GRUB does; normal mode
    # then loads the menu, boot/grub/grub.cfg, from it. Without the search file, root stays the boot device.
    printf '%s\n' \
        "search --no-floppy --set=root --file '${search_filename}'" \
        'set prefix=($root)/boot/grub' \
        >"${work_dir}/grub-embed-bios.cfg"

    install -d -m 0755 -- "${isofs_dir}/boot/grub/i386-pc"
    cp -- "${grub_bios}/"*.mod "${grub_bios}/"*.lst "${isofs_dir}/boot/grub/i386-pc/"
    # The modules that the El Torito image needs to find the medium and load the menu from it; the menu
    # loads the others from boot/grub/i386-pc.
    grub-mkimage -O i386-pc-eltorito -d "${grub_bios}" -p /boot/grub \
        -c "${work_dir}/grub-embed-bios.cfg" \
        -o "${isofs_dir}/boot/grub/i386-pc/eltorito.img" \
        biosdisk iso9660 udf part_msdos part_gpt fat exfat ntfs search search_fs_file search_fs_uuid \
        search_label regexp probe normal configfile linux echo test true font gfxterm vbe all_video \
        sleep reboot halt serial
    install -m 0644 -- "${grub_bios}/boot_hybrid.img" "${work_dir}/grub-boot_hybrid.img"

    # GRUB files on the medium (the UEFI mode copies them too).
    install -d -m 0755 -- "${isofs_dir}/boot/grub"
    cp -r --remove-destination -- "${work_dir}/grub/"* "${isofs_dir}/boot/grub/"

    # Memtest86+ for BIOS (boot/memtest86+/memtest in the GRUB menu).
    if [[ -e "${boot_dir}/memtest86+/memtest.bin" ]]; then
        install -d -m 0755 -- "${isofs_dir}/boot/memtest86+/"
        install -m 0644 -- "${boot_dir}/memtest86+/memtest.bin" "${isofs_dir}/boot/memtest86+/memtest"
        install -m 0644 -- "${pacstrap_dir}/usr/share/licenses/spdx/GPL-2.0-only.txt" \
            "${isofs_dir}/boot/memtest86+/LICENSE"
    fi

    _msg_info "Done! GRUB set up for BIOS booting successfully."
}

_add_xorrisofs_options_bios.grub() {
    xorrisofs_options+=(
        # El Torito boot image for x86 BIOS
        '-eltorito-boot' 'boot/grub/i386-pc/eltorito.img'
        # El Torito boot catalog file
        '-eltorito-catalog' 'boot/grub/boot.cat'
        # Required options to boot with GRUB's El Torito image
        '-no-emul-boot' '-boot-load-size' '4' '-boot-info-table' '--grub2-boot-info'
        # GRUB hybrid MBR: a USB stick with the image starts on BIOS
        '--grub2-mbr' "${work_dir}/grub-boot_hybrid.img"
        # Mark the MBR partition bootable; some BIOS firmware starts nothing else
        '--mbr-force-bootable'
        # Move the first partition away from the start of the ISO to match the expectations of partition editors
        '-partition_offset' '16'
    )
}
