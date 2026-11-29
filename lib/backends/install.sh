# Windows installation from Linux with wimlib: no QEMU/KVM involved.
: "${VED_INSTALL_NO_BCD:=0}"
: "${VED_INSTALL_APPLY_MODE:=auto}"
: "${VED_INSTALL_BCD_SYS_VERSION:=2.4}"
: "${VED_INSTALL_PREPARE:=0}"
: "${VED_INSTALL_WBM_OPTDATA:=}"
: "${VED_INSTALL_PASSWORD:=}"
VED_INSTALL_APPLY_CMD=()

install_wimlib_command() {
    if have wimlib-imagex; then
        printf '%s' "wimlib-imagex"
    elif have wimapply; then
        printf '%s' "wimapply"
    else
        return 1
    fi
}

install_is_url() {
    local value="$1"
    [[ "$value" == http://* || "$value" == https://* ]]
}

install_bcd_sys_url() {
    printf 'https://github.com/jpz4085/BCD-SYS/releases/download/v%s/bcd-sys-%s-x86_64.AppImage' \
        "$VED_INSTALL_BCD_SYS_VERSION" "$VED_INSTALL_BCD_SYS_VERSION"
}

# wimlib built with libntfs-3g can apply an image directly to an NTFS volume,
# which preserves ACLs and reparse points. Otherwise a mounted directory is
# the only option (with reduced Windows-specific metadata).
install_supports_ntfs_volume() {
    local command_name binary
    command_name="$(install_wimlib_command)" || return 1
    binary="$(command -v "$command_name" 2>/dev/null || true)"
    [[ -n "$binary" ]] || return 1
    ldd "$binary" 2>/dev/null | grep -q 'libntfs-3g'
}

install_parse_wiminfo() {
    awk '$1 == "Index:" { idx = $2; next }
         $1 == "Name:" && idx != "" {
             $1 = ""
             sub(/^[[:space:]]+/, "")
             print idx "\t" $0
             idx = ""
         }' <<<"$1"
}

install_xml_escape() {
    local value="$1"
    value="${value//&/&amp;}"
    value="${value//</&lt;}"
    value="${value//>/&gt;}"
    value="${value//\"/&quot;}"
    value="${value//\'/&apos;}"
    printf '%s' "$value"
}

install_build_apply_command() {
    local wim="$1" index="$2" target="$3" mode="$4"
    local command_name

    command_name="$(install_wimlib_command)" || return 1

    if [[ "$mode" == "volume" ]]; then
        VED_INSTALL_APPLY_CMD=("$command_name" apply "$wim" "$index" "$target"
            --include-invalid-names)
    else
        VED_INSTALL_APPLY_CMD=("$command_name" apply "$wim" "$index" "$target"
            --no-acls --no-attributes --include-invalid-names)
    fi
}

install_run() {
    local label="$1"
    shift

    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        info "$label"
        print_command "$@"
        return 0
    fi
    "$@"
}

install_cache_dir() {
    local user_home="${HOME:-/root}"

    if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
        user_home="$(getent passwd "$SUDO_USER" 2>/dev/null | cut -d: -f6 || true)"
        [[ -n "$user_home" ]] || user_home="${HOME:-/root}"
    fi

    printf '%s' "${VED_INSTALL_STORAGE:-$user_home/.local/share/ved/windows}"
}

install_prepare_cache() {
    local base

    base="$(install_cache_dir)"
    mkdir -p "$base" || die "$(t install_cache_failed "$base")"
    VED_INSTALL_CACHE="$base"
}

install_download_url() {
    local url="$1" destination="$2"
    local partial="${destination}.part"

    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        info "$(t install_drying_download "$url")"
        return 0
    fi

    if have curl; then
        install_run "$(t install_downloading "$url")" \
            curl -fL --retry 3 -C - -o "$partial" "$url"
    elif have wget; then
        install_run "$(t install_downloading "$url")" \
            wget -c -O "$partial" "$url"
    else
        die "$(t install_http_missing)"
    fi

    [[ -s "$partial" ]] || die "$(t install_download_failed "$url")"
    mv -f -- "$partial" "$destination"
    printf '%s\n' "$url" >"${destination}.url" 2>/dev/null || true
}

install_reuse_cached_iso() {
    local destination="$1"
    [[ -t 0 ]] || return 0
    confirm_key install_reuse_cached 1 "$destination"
}

install_resolve_source() {
    local source candidate destination url_file cached_url="" partial
    local -a candidates=()

    if [[ -n "$VED_INSTALL_WIM" ]]; then
        [[ -f "$VED_INSTALL_WIM" && -r "$VED_INSTALL_WIM" ]] ||
            die "$(t install_wim_missing_file "$VED_INSTALL_WIM")"
        VED_INSTALL_WIM_PATH="$VED_INSTALL_WIM"
        return 0
    fi

    source="$VED_INSTALL_SOURCE"
    [[ -n "$source" ]] || die "$(t install_source_missing)"

    if install_is_url "$source"; then
        candidate="${source%%\?*}"
        candidate="${candidate##*/}"
        [[ -n "$candidate" ]] || candidate="windows.iso"
        destination="$VED_INSTALL_CACHE/$candidate"
        partial="${destination}.part"
        url_file="${destination}.url"
        [[ ! -f "$url_file" ]] || IFS= read -r cached_url <"$url_file" || true

        if [[ -f "$destination" && -s "$destination" ]]; then
            if [[ -n "$cached_url" && "$cached_url" != "$source" ]]; then
                warn "$(t install_cached_url_changed "$destination")"
            fi
            if install_reuse_cached_iso "$destination"; then
                info "$(t install_iso_cached "$destination")"
            else
                info "$(t install_redownloading "$destination")"
                rm -f -- "$destination" "$partial" "$url_file"
                install_download_url "$source" "$destination"
            fi
        else
            if [[ -s "$partial" ]]; then
                info "$(t install_resuming_download "$partial")"
            fi
            install_download_url "$source" "$destination"
        fi
        source="$destination"
    fi

    [[ -f "$source" && -r "$source" ]] || die "$(t install_iso_missing "$source")"

    VED_INSTALL_ISO_MOUNT="$VED_INSTALL_RUN_ISO"
    mkdir -p "$VED_INSTALL_ISO_MOUNT"
    install_run "$(t install_mounting_iso "$source")" \
        mount -o loop,ro "$source" "$VED_INSTALL_ISO_MOUNT"
    cleanup_add_mount "$VED_INSTALL_ISO_MOUNT"

    candidates=(
        "$VED_INSTALL_ISO_MOUNT/sources/install.wim"
        "$VED_INSTALL_ISO_MOUNT/sources/install.esd"
    )
    for candidate in "${candidates[@]}"; do
        if [[ -f "$candidate" ]]; then
            VED_INSTALL_WIM_PATH="$candidate"
            break
        fi
    done
    if [[ -z "$VED_INSTALL_WIM_PATH" ]]; then
        VED_INSTALL_WIM_PATH="$(find "$VED_INSTALL_ISO_MOUNT/sources" -maxdepth 1 \
            -type f \( -iname 'install.wim' -o -iname 'install.esd' \) \
            -print -quit 2>/dev/null || true)"
    fi
    [[ -n "$VED_INSTALL_WIM_PATH" ]] || die "$(t install_wim_in_iso_missing "$source")"
}

install_select_edition() {
    local command_name output entry index name requested
    local -a entries=()

    command_name="$(install_wimlib_command)" || die "$(t install_wimlib_missing)"
    output="$("$command_name" info "$VED_INSTALL_WIM_PATH")" ||
        die "$(t install_wiminfo_failed "$VED_INSTALL_WIM_PATH")"

    mapfile -t entries < <(install_parse_wiminfo "$output")
    ((${#entries[@]} > 0)) || die "$(t install_no_editions "$VED_INSTALL_WIM_PATH")"

    requested="$VED_INSTALL_EDITION"
    if [[ -z "$requested" && ${#entries[@]} -eq 1 ]]; then
        requested="${entries[0]%%$'\t'*}"
    fi

    if [[ -n "$requested" ]]; then
        for entry in "${entries[@]}"; do
            index="${entry%%$'\t'*}"
            name="${entry#*$'\t'}"
            if [[ "$requested" == "$index" ||
                  "${requested,,}" == "${name,,}" ]]; then
                VED_INSTALL_IMAGE_INDEX="$index"
                VED_INSTALL_IMAGE_NAME="$name"
                info "$(t install_edition_selected "$index - $name")"
                return 0
            fi
        done
        die "$(t install_edition_invalid "$requested")"
    fi

    if [[ ! -t 0 ]]; then
        entry="${entries[0]}"
        VED_INSTALL_IMAGE_INDEX="${entry%%$'\t'*}"
        VED_INSTALL_IMAGE_NAME="${entry#*$'\t'}"
        info "$(t install_edition_selected "$VED_INSTALL_IMAGE_INDEX - $VED_INSTALL_IMAGE_NAME")"
        return 0
    fi

    echo
    info "$(t install_editions)"
    echo
    for index in "${!entries[@]}"; do
        entry="${entries[$index]}"
        printf '  %d) %s\n' "$((index + 1))" "${entry#*$'\t'}"
    done
    echo

    while true; do
        index="$(ask "$(t install_edition_prompt)" "1")"
        if [[ "$index" =~ ^[0-9]+$ ]] &&
            ((index >= 1 && index <= ${#entries[@]})); then
            entry="${entries[$((index - 1))]}"
            VED_INSTALL_IMAGE_INDEX="${entry%%$'\t'*}"
            VED_INSTALL_IMAGE_NAME="${entry#*$'\t'}"
            break
        fi
        warn "$(t invalid_selection)"
    done

    info "$(t install_edition_selected "$VED_INSTALL_IMAGE_INDEX - $VED_INSTALL_IMAGE_NAME")"
}

# lsblk -p prints PKNAME as a full path (/dev/nvme0n1); older util-linux builds
# print only the kernel name (nvme0n1). Normalize both forms here.
install_parent_disk() {
    local device="$1" parent

    parent="$(lsblk -npo PKNAME "$device" 2>/dev/null | head -n1 || true)"
    parent="${parent#/dev/}"
    [[ -n "$parent" ]] || return 1
    printf '/dev/%s' "$parent"
}

install_disk_parent() {
    local device="$1" parent depth=0

    while ((depth < 6)); do
        parent="$(install_parent_disk "$device")" || break
        [[ "$parent" != "$device" ]] || break
        device="$parent"
        depth=$((depth + 1))
    done
    printf '%s' "$device"
}

install_validate_disk() {
    local root_source root_disk

    [[ -b "$VED_DISK" ]] || die "$(t disk_missing "$VED_DISK")"

    # Other partitions of the disk may stay mounted (Linux systems, /home, ...).
    # Only repartitioning a disk that hosts the running system is unsafe.
    if [[ "$VED_INSTALL_PREPARE" -eq 1 ]]; then
        root_source="$(findmnt -no SOURCE / 2>/dev/null || true)"
        if [[ -n "$root_source" ]]; then
            root_disk="$(install_disk_parent "$root_source")"
            if [[ "$(readlink -f "$root_disk")" == "$(readlink -f "$VED_DISK")" ]]; then
                die "$(t install_system_disk_refused "$VED_DISK")"
            fi
        fi
    fi
}

install_partition_mountpoint() {
    local device="$1" mounted

    mounted="$(findmnt -no TARGET "$device" 2>/dev/null | head -n1 || true)"
    if [[ -z "$mounted" ]]; then
        mounted="$(lsblk -nrpo MOUNTPOINT "$device" 2>/dev/null | head -n1 || true)"
    fi
    [[ "$mounted" != "[SWAP]" ]] || mounted=""
    printf '%s' "$mounted"
}

install_validate_target() {
    local parent fstype esp_fstype mounted

    [[ -b "$VED_INSTALL_PARTITION" ]] ||
        die "$(t partition_missing "$VED_INSTALL_PARTITION")"

    # This is the only mount check that matters: the Windows target itself must
    # be free. Unrelated Linux partitions on the same disk are left alone.
    mounted="$(install_partition_mountpoint "$VED_INSTALL_PARTITION")"
    [[ -z "$mounted" ]] ||
        die "$(t install_target_mounted "$VED_INSTALL_PARTITION" "$mounted")"

    parent="$(install_parent_disk "$VED_INSTALL_PARTITION")" || parent=""
    [[ -n "$parent" && "$(readlink -f "$parent")" == "$(readlink -f "$VED_DISK")" ]] ||
        die "$(t install_partition_wrong_disk "$VED_INSTALL_PARTITION" "$VED_DISK")"

    fstype="$(lsblk -nrpo FSTYPE "$VED_INSTALL_PARTITION" 2>/dev/null | head -n1 || true)"
    if [[ "$VED_INSTALL_FORMAT" -eq 1 ]]; then
        # Always wipe, even when the partition is already NTFS: leftover files
        # from a previous Windows (e.g. /$Recycle.Bin) make wimlib fail.
        install_run "$(t install_formatting_target "$VED_INSTALL_PARTITION")" \
            wipefs -a "$VED_INSTALL_PARTITION"
        install_run "$(t install_formatting_target "$VED_INSTALL_PARTITION")" \
            mkfs.ntfs -f "$VED_INSTALL_PARTITION"
    elif [[ "${fstype,,}" != "ntfs" ]]; then
        die "$(t install_target_not_ntfs "$VED_INSTALL_PARTITION" "${fstype:-unknown}")"
    fi

    detect_efi_partition
    esp_fstype="$(lsblk -nrpo FSTYPE "$VED_ESP" 2>/dev/null | head -n1 || true)"
    if [[ "${esp_fstype,,}" != "vfat" && "${esp_fstype,,}" != "fat32" ]]; then
        if [[ "$VED_INSTALL_FORMAT" -eq 1 ]]; then
            install_run "$(t install_formatting_esp "$VED_ESP")" \
                wipefs -a "$VED_ESP"
            install_run "$(t install_formatting_esp "$VED_ESP")" \
                mkfs.vfat -F 32 "$VED_ESP"
        else
            die "$(t install_esp_not_fat "$VED_ESP" "${esp_fstype:-unknown}")"
        fi
    fi
}

install_prepare_partitions() {
    local suffix=""
    local disk="$VED_DISK"

    have sgdisk || die "$(t missing_command sgdisk)"

    [[ "$disk" =~ [0-9]$ ]] && suffix="p"

    info "$(t install_preparing_partitions "$disk")"
    install_run "$(t install_wiping_disk "$disk")" wipefs -a "$disk"
    install_run "$(t install_creating_partitions "$disk")" \
        sgdisk --zap-all "$disk"
    install_run "$(t install_creating_partitions "$disk")" \
        sgdisk -n "1:1M:+300M" -t 1:ef00 -c 1:VED-EFI "$disk"
    install_run "$(t install_creating_partitions "$disk")" \
        sgdisk -n "2:0:+16M" -t 2:0c01 -c 2:VED-MSR "$disk"
    install_run "$(t install_creating_partitions "$disk")" \
        sgdisk -n "3:0:0" -t 3:0700 -c 3:VED-WINDOWS "$disk"
    install_run "$(t install_refresh_partitions "$disk")" partprobe "$disk"

    VED_ESP="${disk}${suffix}1"
    VED_INSTALL_PARTITION="${disk}${suffix}3"
    VED_INSTALL_FORMAT=1

    info "$(t install_partitions_ready "$VED_ESP" "$VED_INSTALL_PARTITION")"
}

install_apply_image() {
    local mode="$VED_INSTALL_APPLY_MODE"

    if [[ "$mode" == "auto" ]]; then
        if install_supports_ntfs_volume; then
            mode="volume"
        else
            warn "$(t install_ntfs_volume_unavailable)"
            mode="directory"
        fi
    fi
    VED_INSTALL_APPLY_ACTUAL="$mode"

    install_build_apply_command "$VED_INSTALL_WIM_PATH" "$VED_INSTALL_IMAGE_INDEX" \
        "$VED_INSTALL_PARTITION" "$mode" || die "$(t install_wimlib_missing)"

    info "$(t install_applying "$VED_INSTALL_IMAGE_NAME")"

    if [[ "$mode" == "directory" && "$VED_DRY_RUN" -eq 0 ]]; then
        VED_INSTALL_TARGET_MOUNT="$VED_INSTALL_RUN_TARGET"
        mkdir -p "$VED_INSTALL_TARGET_MOUNT"
        mount -o rw "$VED_INSTALL_PARTITION" "$VED_INSTALL_TARGET_MOUNT" ||
            die "$(t install_target_mount_failed "$VED_INSTALL_PARTITION")"
        cleanup_add_mount "$VED_INSTALL_TARGET_MOUNT"
        install_build_apply_command "$VED_INSTALL_WIM_PATH" "$VED_INSTALL_IMAGE_INDEX" \
            "$VED_INSTALL_TARGET_MOUNT" "$mode"
    fi

    install_run "$(t install_apply_command)" "${VED_INSTALL_APPLY_CMD[@]}"
}

install_mount_target() {
    [[ "$VED_DRY_RUN" -eq 1 ]] && return 0

    if [[ -z "$VED_INSTALL_TARGET_MOUNT" ]]; then
        VED_INSTALL_TARGET_MOUNT="$VED_INSTALL_RUN_TARGET"
        mkdir -p "$VED_INSTALL_TARGET_MOUNT"
        mount -o rw "$VED_INSTALL_PARTITION" "$VED_INSTALL_TARGET_MOUNT" ||
            die "$(t install_target_mount_failed "$VED_INSTALL_PARTITION")"
        cleanup_add_mount "$VED_INSTALL_TARGET_MOUNT"
    fi
    [[ -d "$VED_INSTALL_TARGET_MOUNT/Windows" ]] ||
        die "$(t install_windows_dir_missing "$VED_INSTALL_TARGET_MOUNT")"
}

install_download_bcd_sys() {
    local version="$VED_INSTALL_BCD_SYS_VERSION"
    local url destination directory

    directory="$VED_INSTALL_CACHE/bcd-sys-$version"
    if [[ -x "$directory/AppRun" ]]; then
        printf '%s' "$directory/AppRun"
        return 0
    fi

    url="$(install_bcd_sys_url)"
    destination="$VED_INSTALL_CACHE/bcd-sys-$version-x86_64.AppImage"
    if [[ ! -f "$destination" || ! -s "$destination" ]]; then
        install_download_url "$url" "$destination"
    fi
    chmod +x "$destination"

    (cd "$VED_INSTALL_CACHE" && "$destination" --appimage-extract >/dev/null 2>&1) ||
        die "$(t install_bcd_extract_failed)"
    [[ -d "$VED_INSTALL_CACHE/squashfs-root" ]] ||
        die "$(t install_bcd_extract_failed)"
    rm -rf -- "$directory"
    mv -- "$VED_INSTALL_CACHE/squashfs-root" "$directory"
    chmod +x "$directory/AppRun" 2>/dev/null || true
    printf '%s' "$directory/AppRun"
}

install_windows_boot_entry_ids() {
    local entries

    have efibootmgr || return 0
    entries="$(efibootmgr -v 2>/dev/null)" || entries="$(efibootmgr 2>/dev/null)" || return 0
    printf '%s\n' "$entries" | awk '
        /^Boot[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]/ {
            low = tolower($0)
            if (index(low, "windows boot manager") || index(low, "bootmgfw.efi"))
                print toupper(substr($0, 5, 4))
        }' | sort -u
}

install_partition_number() {
    local device="$1" name number

    name="${device#/dev/}"
    number="$(cat "/sys/class/block/$name/partition" 2>/dev/null || true)"
    [[ -n "$number" ]] || number="$(lsblk -npo PARTN "$device" 2>/dev/null | head -n1 || true)"
    [[ -n "$number" ]] || return 1
    printf '%s' "$number"
}

install_create_windows_boot_entry() {
    local disk partition output id bootorder new_order old
    local -a old_orders=() cmd=()

    disk="$(install_parent_disk "$VED_ESP")" || die "$(t install_boot_entry_failed "$VED_ESP")"
    partition="$(install_partition_number "$VED_ESP")" ||
        die "$(t install_boot_entry_failed "$VED_ESP")"

    cmd=(efibootmgr -c -d "$disk" -p "$partition" -L 'Windows Boot Manager'
        -l '\EFI\Microsoft\Boot\bootmgfw.efi')
    [[ -z "$VED_INSTALL_WBM_OPTDATA" ]] || cmd+=(-@ "$VED_INSTALL_WBM_OPTDATA")

    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        install_run "$(t install_boot_entry_create)" "${cmd[@]}"
        return 0
    fi

    output="$("${cmd[@]}" 2>&1)" ||
        die "$(t install_boot_entry_failed "$output")"
    id="$(printf '%s\n' "$output" |
        sed -n 's/^Boot\([0-9A-Fa-f]\{4\}\)\*.*/\1/p' | head -n1)"
    [[ -n "$id" ]] || die "$(t install_boot_entry_failed "$output")"
    info "$(t install_boot_entry_created "$id")"

    bootorder="$(efibootmgr 2>/dev/null | sed -n 's/^BootOrder: //p' | head -n1 || true)"
    if [[ -n "$bootorder" ]]; then
        new_order="$id"
        IFS=',' read -r -a old_orders <<<"$bootorder"
        for old in "${old_orders[@]}"; do
            [[ "${old^^}" == "$id" ]] || new_order+=",$old"
        done
        efibootmgr -o "$new_order" >/dev/null 2>&1 ||
            warn "$(t install_boot_order_failed)"
    fi
}

install_ensure_windows_boot_entry() {
    local existing

    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        info "$(t install_boot_entry_dry_run)"
        install_create_windows_boot_entry
        return 0
    fi

    existing="$(install_windows_boot_entry_ids | head -n1 || true)"
    if [[ -n "$existing" ]]; then
        info "$(t install_boot_entry_found "Boot$existing")"
        return 0
    fi

    info "$(t install_boot_entry_create)"
    install_create_windows_boot_entry
}

install_install_boot() {
    local bcd_sys esp_mount esp_options directory opt_data

    if [[ "$VED_INSTALL_NO_BCD" -eq 1 ]]; then
        warn "$(t install_bcd_skipped)"
        return 0
    fi

    # Reuse an existing EFI mount (e.g. /boot/efi of another Linux installation)
    # instead of mounting the same filesystem a second time.
    esp_mount="$(findmnt -no TARGET "$VED_ESP" 2>/dev/null | head -n1 || true)"
    if [[ -n "$esp_mount" ]]; then
        VED_INSTALL_ESP_MOUNT="$esp_mount"
        info "$(t install_esp_reused "$VED_ESP" "$esp_mount")"
        esp_options="$(findmnt -no OPTIONS "$VED_ESP" 2>/dev/null | head -n1 || true)"
        if [[ ",$esp_options," == *",ro,"* ]]; then
            die "$(t install_esp_readonly "$esp_mount")"
        fi
    else
        VED_INSTALL_ESP_MOUNT="$VED_INSTALL_RUN_ESP"
        mkdir -p "$VED_INSTALL_ESP_MOUNT"
        install_run "$(t install_mounting_esp "$VED_ESP")" \
            mount -o rw "$VED_ESP" "$VED_INSTALL_ESP_MOUNT"
        cleanup_add_mount "$VED_INSTALL_ESP_MOUNT"
    fi

    if [[ -n "$VED_INSTALL_BCD_SYS" ]]; then
        bcd_sys="$VED_INSTALL_BCD_SYS"
        have "$bcd_sys" || [[ -x "$bcd_sys" ]] ||
            die "$(t install_bcd_sys_missing "$bcd_sys")"
    elif have bcd-sys; then
        bcd_sys="$(command -v bcd-sys)"
    else
        bcd_sys="$(install_download_bcd_sys)"
    fi

    # BCD-SYS ships the firmware option data that Windows expects. Reuse it when
    # we have to create the UEFI entry ourselves.
    VED_INSTALL_WBM_OPTDATA=""
    directory="$(dirname "$bcd_sys")"
    opt_data="$directory/usr/share/BCD-SYS/Templates/wbmoptdata.bin"
    [[ ! -f "$opt_data" ]] || VED_INSTALL_WBM_OPTDATA="$opt_data"

    info "$(t install_bcd_running)"
    # -c is essential: without it BCD-SYS merges the new OS into the existing
    # BCD, leaving old Windows 10/11 entries that point at the previous install
    # and drop into recovery. -f uefi lets BCD-SYS register/replace the NVRAM
    # entry; do not pass -s here, as that disables NVRAM handling entirely.
    if ! install_run "$(t install_bcd_command)" \
        "$bcd_sys" "$VED_INSTALL_TARGET_MOUNT" -c -f uefi; then
        warn "$(t install_bcd_retry_with_esp)"
        install_run "$(t install_bcd_command)" \
            "$bcd_sys" "$VED_INSTALL_TARGET_MOUNT" -c -f uefi -s "$VED_INSTALL_ESP_MOUNT" ||
            die "$(t install_bcd_failed)"
    fi

    if [[ "$VED_DRY_RUN" -eq 0 &&
          ! -f "$VED_INSTALL_ESP_MOUNT/EFI/Microsoft/Boot/BCD" ]]; then
        warn "$(t install_bcd_missing)"
    fi
    install_ensure_windows_boot_entry
}

install_validate_account_name() {
    local user="$1"
    [[ "$user" =~ ^[A-Za-z0-9._-]{1,20}$ ]]
}

install_validate_account_password() {
    local password="$1"
    [[ "$password" != *'"'* && "$password" != *'%'* && "$password" != *'!'* &&
       "$password" != *'|'* && "$password" != *'&'* && "$password" != *'<'* &&
       "$password" != *'>'* && "$password" != *'^'* && "$password" != *\\* &&
       "$password" != *'('* && "$password" != *')'* ]]
}

install_resolve_password() {
    [[ -z "$VED_INSTALL_PASSWORD" ]] || return 0

    if [[ -n "${VED_INSTALL_PASSWORD_FILE:-}" &&
          -r "${VED_INSTALL_PASSWORD_FILE}" ]]; then
        IFS= read -r VED_INSTALL_PASSWORD <"${VED_INSTALL_PASSWORD_FILE}" || true
    elif [[ -t 0 ]]; then
        read -r -s -p "$(t install_password_prompt)" VED_INSTALL_PASSWORD || true
        printf '\n'
    fi
}

install_write_firstboot_script() {
    local user="$1" password="${2:-}" directory script setup_complete

    directory="$VED_INSTALL_TARGET_MOUNT/Windows/Setup/Scripts"
    mkdir -p "$directory" || die "$(t install_firstboot_failed "$directory")"
    script="$directory/ved-configure.cmd"
    setup_complete="$directory/SetupComplete.cmd"

    cat >"$script" <<'CMD'
@echo off
setlocal

:: Configuracion de usuario (cambia Administradores por Administrators en ISOs en ingles)
set "USUARIO=__VED_USER__"
set "PASS=__VED_PASS__"
set "GRUPO_ADMIN=Administradores"
for /f "tokens=*" %%G in ('powershell -NoProfile -Command ^"(Get-LocalGroup -SID S-1-5-32-544).Name^"') do set "GRUPO_ADMIN=%%G"

echo [1/3] Creando y habilitando cuenta local "%USUARIO%"...
if "%PASS%"=="" (
    net user "%USUARIO%" /add
) else (
    net user "%USUARIO%" "%PASS%" /add
)
net user "%USUARIO%" /active:yes
net localgroup "%GRUPO_ADMIN%" "%USUARIO%" /add

echo [2/3] Aplicando claves del registro para omitir OOBE y cerrar Setup...
reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\OOBE" /v BypassNRO /t REG_DWORD /d 1 /f
reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\OOBE" /v SkipMachineOOBE /t REG_DWORD /d 1 /f
reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" /v AutoAdminLogon /t REG_SZ /d 0 /f
reg add "HKLM\SYSTEM\Setup\Status\ChildCompletion" /v setup.exe /t REG_DWORD /d 3 /f
reg add "HKLM\SYSTEM\Setup" /v SetupType /t REG_DWORD /d 0 /f
reg add "HKLM\SYSTEM\Setup" /v SystemSetupInProgress /t REG_DWORD /d 0 /f

echo [3/3] Cuenta lista. Reinicia o cierra sesion para entrar con "%USUARIO%".
endlocal
exit /b 0
CMD

    sed -i \
        -e "s|__VED_USER__|$user|" \
        -e "s|__VED_PASS__|$password|" \
        -e 's/$/\r/' \
        "$script" || die "$(t install_firstboot_failed "$script")"

    # Also cover the case where Windows Setup has not been finalised yet.
    cat >"$setup_complete" <<'CMD'
@echo off
call "%~dp0ved-configure.cmd"
exit /b 0
CMD
    sed -i 's/$/\r/' "$setup_complete" ||
        die "$(t install_firstboot_failed "$setup_complete")"

    printf '%s' "$script"
}

install_reged_import() {
    local hive="$1" prefix="$2" reg="$3" out

    out="$VED_RUN_DIR/install-reged-$(basename "$hive").log"
    info "$(t install_reg_command)"

    # reged exits 2 after a successful commit in the chntpw 140201 builds, so
    # validate the transcript instead of relying on its status.
    reged -C -I "$hive" "$prefix" "$reg" >"$out" 2>&1 || true
    cat "$out"

    if ! grep -Fq 'operation SUCCEEDED!' "$out" ||
       { ! grep -Fq -- '- OK' "$out" && ! grep -Fq 'None!' "$out"; }; then
        die "$(t install_reg_failed "$hive")"
    fi
}

install_write_oobe_registry() {
    local mount="$VED_INSTALL_TARGET_MOUNT" config software_reg system_reg
    local firstboot="${1:-}" command escaped

    have reged || die "$(t install_reged_missing)"
    config="$mount/Windows/System32/config"
    [[ -f "$config/SOFTWARE" && -f "$config/SYSTEM" ]] ||
        die "$(t install_hive_missing "$config")"

    software_reg="$VED_RUN_DIR/install-oobe-software.reg"
    system_reg="$VED_RUN_DIR/install-oobe-system.reg"

    {
        printf 'Windows Registry Editor Version 5.00\r\n\r\n'
        printf '[HKEY_LOCAL_MACHINE\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\OOBE]\r\n'
        printf '"BypassNRO"=dword:00000001\r\n'
        printf '"SkipMachineOOBE"=dword:00000001\r\n'
        printf '\r\n'
        printf '[HKEY_LOCAL_MACHINE\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Winlogon]\r\n'
        printf '"AutoAdminLogon"="0"\r\n'
        if [[ -n "$firstboot" ]]; then
            command="cmd.exe /c \"$firstboot\""
            escaped="${command//\\/\\\\}"
            escaped="${escaped//\"/\\\"}"
            printf '\r\n[HKEY_LOCAL_MACHINE\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\RunOnce]\r\n'
            printf '"VEDConfigure"="%s"\r\n' "$escaped"
        fi
    } >"$software_reg" || die "$(t install_reg_failed "$software_reg")"

    {
        printf 'Windows Registry Editor Version 5.00\r\n\r\n'
        printf '[HKEY_LOCAL_MACHINE\\SYSTEM\\Setup\\Status\\ChildCompletion]\r\n'
        printf '"setup.exe"=dword:00000003\r\n'
        printf '\r\n'
        printf '[HKEY_LOCAL_MACHINE\\SYSTEM\\Setup]\r\n'
        printf '"SetupType"=dword:00000000\r\n'
        printf '"SystemSetupInProgress"=dword:00000000\r\n'
    } >"$system_reg" || die "$(t install_reg_failed "$system_reg")"

    install_reged_import "$config/SOFTWARE" \
        'HKEY_LOCAL_MACHINE\SOFTWARE' "$software_reg"
    install_reged_import "$config/SYSTEM" \
        'HKEY_LOCAL_MACHINE\SYSTEM' "$system_reg"
}

install_sam_user_exists() {
    local user="$1" sam="$2"

    sampasswd -l "$sam" 2>/dev/null | awk -F: -v wanted="${user,,}" '
        tolower($2) == wanted { found = 1 }
        END { exit found ? 0 : 1 }
    '
}

install_activate_offline_admin() {
    local user="$1" sam="$2" log input

    log="$VED_RUN_DIR/install-chntpw.log"
    input="$VED_RUN_DIR/install-chntpw-input"
    info "$(t install_account_sam_command "$user")"

    # chntpw uses exit code 2 even when the hive was written successfully, so
    # verify the transcript instead of the status.
    printf '2\n3\ny\nq\ny\n' >"$input" ||
        die "$(t install_account_sam_failed "$user")"
    chntpw -u "$user" "$sam" <"$input" >"$log" 2>&1 || true

    if grep -Fq 'Cannot find user' "$log"; then
        die "$(t install_account_sam_failed "$user")"
    fi
    if ! grep -Fq 'OK' "$log" && ! grep -Fq 'None!' "$log"; then
        die "$(t install_account_sam_failed "$user")"
    fi
}

install_mount_is_readonly() {
    local mount="$1" options

    options="$(findmnt -no OPTIONS "$mount" 2>/dev/null || true)"
    [[ -n "$options" ]] || return 1
    printf '%s\n' "${options//,/$'\n'}" | grep -qx 'ro'
}

install_configure_existing_account() {
    local answer user sam firstboot

    if [[ -t 0 && "$VED_ASSUME_YES" -ne 1 ]]; then
        answer="$(ask "$(t install_config_account_prompt)" "s")"
        case "$answer" in
            n|N|no|NO|No)
                info "$(t install_config_skipped)"
                return 0
                ;;
        esac
        user="$(ask "$(t install_account_user "${VED_INSTALL_USER:-bit}")" \
            "${VED_INSTALL_USER:-bit}")"
    else
        [[ -n "$VED_INSTALL_USER" ]] ||
            die "$(t install_config_user_required)"
        user="$VED_INSTALL_USER"
    fi

    install_validate_account_name "$user" ||
        die "$(t install_account_invalid "$user")"
    VED_INSTALL_USER="$user"

    have chntpw || die "$(t install_sam_tools_missing)"
    have sampasswd || die "$(t install_sam_tools_missing)"
    sam="$VED_INSTALL_TARGET_MOUNT/Windows/System32/config/SAM"
    [[ -f "$sam" ]] || die "$(t install_hive_missing "$sam")"

    if install_sam_user_exists "$user" "$sam"; then
        install_activate_offline_admin "$user" "$sam"
        install_write_oobe_registry
        info "$(t install_account_activated "$user")"
        info "$(t install_config_reboot_hint)"
        return 0
    fi

    # chntpw cannot create a new SAM account non-interactively. Stage the
    # user-supplied first-boot script instead: RunOnce (and SetupComplete.cmd,
    # if Setup has not finished yet) launches it after the next boot.
    warn "$(t install_config_user_missing "$user")"
    install_resolve_password
    install_validate_account_password "$VED_INSTALL_PASSWORD" ||
        die "$(t install_account_password_invalid)"
    info "$(t install_config_preparing "$user")"
    firstboot="$(install_write_firstboot_script "$user" "$VED_INSTALL_PASSWORD")"
    install_write_oobe_registry "$firstboot"
    info "$(t install_config_staged "$user")"
}

install_write_unattend() {
    local directory

    [[ "$VED_DRY_RUN" -eq 1 ]] && return 0

    # Keep this minimal: account creation and the Setup-state registry keys are
    # deliberately applied later by the install-config backend, after Windows
    # has booted once. Injecting them into a freshly applied image can make
    # Windows Setup enter recovery.
    directory="$VED_INSTALL_TARGET_MOUNT/Windows/Panther"
    mkdir -p "$directory" || die "$(t install_unattend_failed "$directory")"

    {
        printf '%s\n' '<?xml version="1.0" encoding="utf-8"?>'
        printf '%s\n' '<unattend xmlns="urn:schemas-microsoft-com:unattend">'
        printf '%s\n' '  <settings pass="oobeSystem">'
        printf '%s\n' '    <component name="Microsoft-Windows-Shell-Setup" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS">'
        printf '%s\n' '      <OOBE>'
        printf '%s\n' '        <HideEULAPage>true</HideEULAPage>'
        printf '%s\n' '        <HideOEMRegistrationScreen>true</HideOEMRegistrationScreen>'
        printf '%s\n' '        <HideOnlineAccountScreens>true</HideOnlineAccountScreens>'
        printf '%s\n' '        <HideWirelessSetupInOOBE>true</HideWirelessSetupInOOBE>'
        printf '%s\n' '        <ProtectYourPC>3</ProtectYourPC>'
        printf '%s\n' '      </OOBE>'
        printf '%s\n' '    </component>'
        printf '%s\n' '  </settings>'
        printf '%s\n' '</unattend>'
    } > "$directory/unattend.xml" ||
        die "$(t install_unattend_failed "$directory")"
}

install_dry_run_plan() {
    local command_name="wimlib-imagex" source="$VED_INSTALL_SOURCE"
    local wim="$VED_INSTALL_WIM"

    if install_wimlib_command >/dev/null 2>&1; then
        command_name="$(install_wimlib_command)"
    fi

    if install_is_url "$source"; then
        info "$(t dry_run)"
        print_command curl -fL --retry 3 -C - -o "$VED_INSTALL_CACHE/${source##*/}" "$source"
    fi

    if [[ -n "$source" ]]; then
        info "$(t dry_run)"
        print_command mount -o loop,ro "$source" "$VED_INSTALL_RUN_ISO"
        [[ -n "$wim" ]] || wim="$VED_INSTALL_CACHE/${source##*/}:sources/install.wim"
    fi
    [[ -n "$wim" ]] || wim="<install.wim>"
    info "$(t dry_run)"
    print_command "$command_name" info "$wim"
    if [[ "$VED_INSTALL_PREPARE" -eq 1 ]]; then
        print_command sgdisk --zap-all "$VED_DISK"
        print_command sgdisk -n 1:1M:+300M -t 1:ef00 "$VED_DISK"
        print_command sgdisk -n 2:0:+16M -t 2:0c01 "$VED_DISK"
        print_command sgdisk -n 3:0:0 -t 3:0700 "$VED_DISK"
    fi
    print_command "$command_name" apply "$wim" "${VED_INSTALL_EDITION:-1}" \
        "${VED_INSTALL_PARTITION:-<partition>}" --include-invalid-names
    if [[ "$VED_INSTALL_NO_BCD" -eq 0 ]]; then
        print_command "$(install_bcd_sys_url)"
        print_command bcd-sys "$VED_INSTALL_RUN_TARGET" -s "$VED_INSTALL_RUN_ESP"
    fi
}

install_config_dry_run_plan() {
    local target="${VED_INSTALL_RUN_TARGET:-<mount>}"
    local user="${VED_INSTALL_USER:-bit}"
    local partition="${VED_INSTALL_PARTITION:-<partition>}"

    info "$(t dry_run)"
    print_command mount -o rw "$partition" "$target"
    print_command chntpw -u "$user" "$target/Windows/System32/config/SAM"
    print_command write "$target/Windows/Setup/Scripts/ved-configure.cmd"
    print_command reged -C -I "$target/Windows/System32/config/SOFTWARE" \
        'HKEY_LOCAL_MACHINE\SOFTWARE' '<oobe-software.reg>'
    print_command reged -C -I "$target/Windows/System32/config/SYSTEM" \
        'HKEY_LOCAL_MACHINE\SYSTEM' '<oobe-system.reg>'
}

install_boot_with_qemu() {
    local loader="EFI/Microsoft/Boot/bootmgfw.efi"
    local esp_mount="${VED_INSTALL_ESP_MOUNT:-}" parent_disk

    # QEMU attaches the raw disk; a leftover directory-mode mount would give it
    # a second, conflicting view of the same NTFS filesystem.
    if [[ -n "$VED_INSTALL_TARGET_MOUNT" ]]; then
        umount_path "$VED_INSTALL_TARGET_MOUNT"
        VED_INSTALL_TARGET_MOUNT=""
    fi

    [[ -n "$esp_mount" ]] || esp_mount="$(partition_mountpoint "$VED_ESP")"
    parent_disk="$(install_parent_disk "$VED_INSTALL_PARTITION")" || parent_disk=""
    [[ -n "$parent_disk" ]] && VED_DISK="$parent_disk"
    VED_ROOT_PARTITION="$VED_INSTALL_PARTITION"
    VED_GUEST_OS="windows"

    if [[ -n "$esp_mount" && -f "$esp_mount/$loader" ]]; then
        VED_EFI_LOADER="$loader"
        VED_EFI_LOADER_SET=1
    else
        # Let the normal QEMU loader menu choose a fallback.
        VED_EFI_LOADER_SET=0
    fi

    info "$(t install_qemu_starting)"
    backend_qemu
}

install_finish() {
    local option

    [[ "$VED_DRY_RUN" -eq 0 && -t 0 && "$VED_ASSUME_YES" -ne 1 ]] || return 0

    echo
    info "$(t install_after_title)"
    printf '  1) %s\n' "$(t install_after_reboot)"
    printf '  2) %s\n' "$(t install_after_qemu)"
    printf '  0) %s\n' "$(t install_after_none)"
    echo

    option="$(ask "$(t install_after_prompt)" "0")"
    case "$option" in
        1)
            confirm_key install_reboot_confirm 0 || return 0
            sync
            if have systemctl; then
                systemctl reboot
            else
                reboot
            fi
            ;;
        2)
            install_boot_with_qemu
            ;;
        0|'')
            :
            ;;
        *)
            warn "$(t invalid_option)"
            ;;
    esac
}

backend_install() {
    install_prepare_cache
    VED_INSTALL_RUN_ISO="$VED_RUN_DIR/iso"
    VED_INSTALL_RUN_TARGET="$VED_RUN_DIR/windows"
    VED_INSTALL_RUN_ESP="$VED_RUN_DIR/esp"

    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        install_dry_run_plan
        return 0
    fi

    install_validate_disk
    install_resolve_source
    install_select_edition

    if [[ "$VED_INSTALL_PREPARE" -eq 0 ]]; then
        install_validate_target
    fi

    local confirm_key_name="confirm_install"
    [[ "$VED_INSTALL_PREPARE" -eq 1 ]] && confirm_key_name="confirm_prepare"
    confirm_key "$confirm_key_name" 0 || {
        info "$(t aborted)"
        return 0
    }

    if [[ "$VED_INSTALL_PREPARE" -eq 1 ]]; then
        install_prepare_partitions
    fi

    install_apply_image
    install_mount_target
    install_install_boot
    install_write_unattend

    sync
    info "$(t install_done "$VED_INSTALL_PARTITION")"
    info "$(t install_next_hint)"
    info "$(t install_stale_entry_hint)"
    info "$(t install_config_hint "$VED_INSTALL_PARTITION")"
    install_finish
}

backend_install_config() {
    local mounted parent old_write

    VED_INSTALL_RUN_TARGET="$VED_RUN_DIR/windows"

    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        install_config_dry_run_plan
        return 0
    fi

    [[ -b "$VED_INSTALL_PARTITION" ]] ||
        die "$(t partition_missing "$VED_INSTALL_PARTITION")"

    if [[ -n "$VED_DISK" ]]; then
        parent="$(install_disk_parent "$VED_INSTALL_PARTITION")"
        [[ "$(readlink -f "$parent")" == "$(readlink -f "$VED_DISK")" ]] ||
            die "$(t install_partition_wrong_disk "$VED_INSTALL_PARTITION" "$VED_DISK")"
    fi

    mounted="$(install_partition_mountpoint "$VED_INSTALL_PARTITION")"
    if [[ -n "$mounted" ]]; then
        install_mount_is_readonly "$mounted" &&
            die "$(t install_target_readonly "$mounted")"
        VED_INSTALL_TARGET_MOUNT="$mounted"
        info "$(t install_target_reused "$VED_INSTALL_PARTITION" "$mounted")"
    else
        # Reuse the shared Windows mounter so hibernation/Fast Startup and
        # BitLocker are checked before any write to the partition.
        old_write="$VED_WINDOWS_WRITE"
        VED_WINDOWS_WRITE=1
        windows_mount_partition "$VED_INSTALL_PARTITION" "$VED_INSTALL_RUN_TARGET"
        VED_WINDOWS_WRITE="$old_write"
        VED_INSTALL_TARGET_MOUNT="$VED_WINDOWS_MOUNT"
    fi

    install_mount_target
    install_configure_existing_account

    sync
    info "$(t install_config_done)"
}
