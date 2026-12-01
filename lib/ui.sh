# core.sh owns this default; repeat it here so standalone shellcheck runs see it.
: "${VED_WINDOWS_DRIVE:=C}"

require_tty() {
    if [[ ! -t 0 ]]; then
        die "$(t no_tty)"
    fi
}

ask() {
    local prompt="$1"
    local default="$2"
    local answer=""

    require_tty
    read -r -p "$prompt" answer || answer=""
    printf '%s' "${answer:-$default}"
}

confirm_key() {
    local key="$1"
    local default_yes="${2:-0}"
    local default answer

    shift
    if (($# > 0)); then shift; fi

    if [[ "$VED_ASSUME_YES" -eq 1 ]]; then
        return 0
    fi

    if [[ "$default_yes" -eq 1 ]]; then
        default="y"
    else
        default="n"
    fi

    answer="$(ask "$(t "$key" "$@")" "$default")"
    case "${answer,,}" in
        y|yes|s|si|sí) return 0 ;;
        *) return 1 ;;
    esac
}

select_backend() {
    local option

    if [[ "$VED_BACKEND_SET" -eq 1 ]]; then
        return
    fi

    if [[ ! -t 0 ]]; then
        VED_BACKEND="qemu"
        return
    fi

    echo
    info "$(t select_action)"
    printf '  1) %s\n' "$(t backend_qemu)"
    printf '  2) %s\n' "$(t backend_chroot)"
    printf '  3) %s\n' "$(t backend_nspawn)"
    printf '  4) %s\n' "$(t backend_powershell)"
    printf '  5) %s\n' "$(t backend_docker)"
    printf '  6) %s\n' "$(t backend_install)"
    printf '  7) %s\n' "$(t backend_uefi)"
    printf '  8) %s\n' "$(t backend_install_config)"
    printf '  9) %s\n' "$(t backend_snapshot)"
    printf ' 10) %s\n' "$(t backend_drivers)"
    echo

    option="$(ask "$(t select_backend_prompt)" "1")"
    case "$option" in
        1) VED_BACKEND="qemu" ;;
        2) VED_BACKEND="chroot" ;;
        3) VED_BACKEND="nspawn" ;;
        4) VED_BACKEND="powershell" ;;
        5) VED_BACKEND="docker" ;;
        6) VED_BACKEND="install" ;;
        7) VED_BACKEND="uefi" ;;
        8) VED_BACKEND="install_config" ;;
        9) VED_BACKEND="snapshot" ;;
        10) VED_BACKEND="drivers" ;;
        *) die "$(t invalid_option)" ;;
    esac
    VED_BACKEND_SET=1
}

select_shell() {
    local option

    echo
    info "$(t select_shell)"
    printf '  1) %s\n' "$(t shell_pwsh)"
    printf '  2) %s\n' "$(t shell_cmd)"
    printf '  3) %s\n' "$(t shell_update)"
    printf '  4) %s\n' "$(t shell_update_auto)"
    printf '  5) %s\n' "$(t shell_update_auto_vm)"
    printf '  6) %s\n' "$(t shell_update_manual)"
    echo

    option="$(ask "$(t select_shell_prompt)" "1")"
    case "$option" in
        1) VED_SHELL="pwsh" ;;
        2) VED_SHELL="cmd" ;;
        3) VED_SHELL="update" ;;
        4)
            VED_SHELL="update"
            VED_UPDATE_AUTO=1
            VED_WINDOWS_WRITE=1
            VED_WINDOWS_WRITE_SET=1
            ;;
        5)
            VED_SHELL="update"
            VED_UPDATE_AUTO=1
            VED_UPDATE_VM=1
            VED_WINDOWS_WRITE=1
            VED_WINDOWS_WRITE_SET=1
            ;;
        6)
            VED_SHELL="update"
            VED_UPDATE_MANUAL=1
            VED_WINDOWS_WRITE=1
            VED_WINDOWS_WRITE_SET=1
            ;;
        *) die "$(t invalid_option)" ;;
    esac
    VED_SHELL_SET=1
}

select_install_disk() {
    local -a disks=()
    local disk_info option index

    mapfile -t disks < <(list_disks)
    ((${#disks[@]} > 0)) || die "$(t no_disks)"

    echo
    info "$(t install_select_disk)"
    echo
    for index in "${!disks[@]}"; do
        disk_info="$(lsblk -dnpo SIZE,MODEL,TRAN,RM "${disks[$index]}" 2>/dev/null | tr -s ' ' || true)"
        printf '  %d) %s - %s\n' "$((index + 1))" "${disks[$index]}" "$disk_info"
    done
    echo
    info "$(t install_disk_warning)"

    while true; do
        option="$(ask "$(t install_select_disk_prompt)" "1")"
        if [[ "$option" =~ ^[0-9]+$ ]] &&
            ((option >= 1 && option <= ${#disks[@]})); then
            VED_DISK="${disks[$((option - 1))]}"
            break
        fi
        warn "$(t invalid_selection)"
    done

    info "$(t selected_disk)"
    printf '  %s\n' "$VED_DISK"
}

select_install_partition() {
    local -a partitions=()
    local part info_line option index

    [[ -b "$VED_DISK" ]] || die "$(t disk_missing "$VED_DISK")"

    while read -r part _; do
        partitions+=("$part")
    done < <(lsblk -nrpo NAME,TYPE "$VED_DISK" 2>/dev/null | awk '$2 == "part" {print $1, $2}')

    if ((${#partitions[@]} == 0)); then
        info "$(t install_no_partitions "$VED_DISK")"
        VED_INSTALL_PREPARE=1
        return
    fi

    echo
    info "$(t install_select_partition)"
    echo
    for index in "${!partitions[@]}"; do
        part="${partitions[$index]}"
        info_line="$(lsblk -dnpo SIZE,FSTYPE,LABEL "$part" 2>/dev/null | tr -s ' ' || true)"
        printf '  %d) %s - %s\n' "$((index + 1))" "$part" "$info_line"
    done
    echo
    printf '  0) %s\n' "$(t install_prepare_option)"
    echo

    while true; do
        option="$(ask "$(t install_select_partition_prompt)" "1")"
        if [[ "$option" =~ ^[0-9]+$ ]] &&
            ((option >= 0 && option <= ${#partitions[@]})); then
            break
        fi
        warn "$(t invalid_selection)"
    done

    if ((option == 0)); then
        VED_INSTALL_PREPARE=1
        return
    fi

    VED_INSTALL_PARTITION="${partitions[$((option - 1))]}"
    info "$(t selected_partition)"
    printf '  %s\n' "$VED_INSTALL_PARTITION"
}

select_install_config_partition() {
    local -a partitions=()
    local part info_line option index

    [[ -b "$VED_DISK" ]] || die "$(t disk_missing "$VED_DISK")"
    mapfile -t partitions < <(windows_partition_candidates "$VED_DISK")
    ((${#partitions[@]} > 0)) || die "$(t windows_no_partition "$VED_DISK")"

    if ((${#partitions[@]} == 1)); then
        VED_INSTALL_PARTITION="${partitions[0]}"
        printf '%s\n' "$VED_INSTALL_PARTITION"
        return
    fi

    echo
    info "$(t install_config_select_partition)"
    echo
    for index in "${!partitions[@]}"; do
        part="${partitions[$index]}"
        info_line="$(lsblk -dnpo SIZE,FSTYPE,LABEL "$part" 2>/dev/null | tr -s ' ' || true)"
        printf '  %d) %s - %s\n' "$((index + 1))" "$part" "$info_line"
    done
    echo

    while true; do
        option="$(ask "$(t install_config_select_partition_prompt)" "1")"
        if [[ "$option" =~ ^[0-9]+$ ]] &&
            ((option >= 1 && option <= ${#partitions[@]})); then
            break
        fi
        warn "$(t invalid_selection)"
    done

    VED_INSTALL_PARTITION="${partitions[$((option - 1))]}"
    info "$(t selected_partition)"
    printf '  %s\n' "$VED_INSTALL_PARTITION"
}

select_snapshot_partition() {
    local title_key="${1:-snapshot_partition_title}"
    local prompt_key="${2:-snapshot_partition_prompt}"
    local -a partitions=()
    local part info_line option index

    [[ -b "$VED_DISK" ]] || die "$(t disk_missing "$VED_DISK")"
    mapfile -t partitions < <(windows_partition_candidates "$VED_DISK")
    ((${#partitions[@]} > 0)) || die "$(t windows_no_partition "$VED_DISK")"

    if ((${#partitions[@]} == 1)); then
        VED_INSTALL_PARTITION="${partitions[0]}"
        VED_SNAPSHOT_PARTITION="${partitions[0]}"
        printf '%s\n' "$VED_SNAPSHOT_PARTITION"
        return
    fi

    echo
    info "$(t "$title_key")"
    echo
    for index in "${!partitions[@]}"; do
        part="${partitions[$index]}"
        info_line="$(lsblk -dnpo SIZE,FSTYPE,LABEL "$part" 2>/dev/null | tr -s ' ' || true)"
        printf '  %d) %s - %s\n' "$((index + 1))" "$part" "$info_line"
    done
    echo

    while true; do
        option="$(ask "$(t "$prompt_key")" "1")"
        if [[ "$option" =~ ^[0-9]+$ ]] &&
            ((option >= 1 && option <= ${#partitions[@]})); then
            break
        fi
        warn "$(t invalid_selection)"
    done

    VED_INSTALL_PARTITION="${partitions[$((option - 1))]}"
    VED_SNAPSHOT_PARTITION="$VED_INSTALL_PARTITION"
    info "$(t selected_partition)"
    printf '  %s\n' "$VED_SNAPSHOT_PARTITION"
}

select_snapshot_restore_target() {
    select_snapshot_partition \
        snapshot_restore_target_title snapshot_restore_target_prompt
}

select_drivers_partition() {
    select_snapshot_partition drivers_partition_title drivers_partition_prompt
    VED_DRIVERS_PARTITION="$VED_INSTALL_PARTITION"
}

select_snapshot_action() {
    local option

    echo
    info "$(t snapshot_action_title)"
    printf '  1) %s\n' "$(t snapshot_action_backup)"
    printf '  2) %s\n' "$(t snapshot_action_restore)"
    printf '  3) %s\n' "$(t snapshot_action_list)"
    echo

    option="$(ask "$(t snapshot_action_prompt)" "1")"
    case "$option" in
        1) VED_SNAPSHOT_ACTION="backup" ;;
        2) VED_SNAPSHOT_ACTION="restore" ;;
        3) VED_SNAPSHOT_ACTION="list" ;;
        *) die "$(t invalid_option)" ;;
    esac
}

select_drivers_action() {
    local option

    echo
    info "$(t drivers_action_title)"
    printf '  1) %s\n' "$(t drivers_action_scan)"
    printf '  2) %s\n' "$(t drivers_action_install)"
    printf '  3) %s\n' "$(t drivers_action_list)"
    printf '  4) %s\n' "$(t drivers_action_download)"
    printf '  5) %s\n' "$(t drivers_action_search)"
    echo

    option="$(ask "$(t drivers_action_prompt)" "1")"
    case "$option" in
        1) VED_DRIVERS_ACTION="scan" ;;
        2) VED_DRIVERS_ACTION="install" ;;
        3) VED_DRIVERS_ACTION="list" ;;
        4) VED_DRIVERS_ACTION="download" ;;
        5)
            VED_DRIVERS_ACTION="download"
            VED_DRIVERDEX_SEARCH_ONLY=1
            ;;
        *) die "$(t invalid_option)" ;;
    esac

    if [[ "$VED_DRIVERS_ACTION" == "install" && -z "$VED_DRIVERS_DRIVER_DIR" ]]; then
        VED_DRIVERS_DRIVER_DIR="$(ask "$(t drivers_dir_prompt)" "")"
    fi
}

select_snapshot_mode() {
    local option

    echo
    info "$(t snapshot_mode_title)"
    printf '  1) %s\n' "$(t snapshot_mode_files)"
    printf '  2) %s\n' "$(t snapshot_mode_raw)"
    echo

    option="$(ask "$(t snapshot_mode_prompt)" "1")"
    case "$option" in
        1) VED_SNAPSHOT_MODE="files" ;;
        2) VED_SNAPSHOT_MODE="raw" ;;
        *) die "$(t invalid_option)" ;;
    esac
    VED_SNAPSHOT_MODE_SET=1
}

select_snapshot_name() {
    local -a files=()
    local file option

    snapshot_prepare_storage
    mapfile -t files < <(snapshot_meta_files)
    ((${#files[@]} > 0)) || die "$(t snapshot_list_empty "$VED_SNAPSHOT_STORAGE_DIR")"

    snapshot_list_snapshots
    echo
    while true; do
        option="$(ask "$(t snapshot_select_prompt)" "1")"
        if [[ "$option" =~ ^[0-9]+$ ]] &&
            ((option >= 1 && option <= ${#files[@]})); then
            break
        fi
        warn "$(t invalid_selection)"
    done

    file="${files[$((option - 1))]}"
    VED_SNAPSHOT_META="$VED_SNAPSHOT_STORAGE_DIR/$file"
    VED_SNAPSHOT_NAME="$(snapshot_read_meta "$VED_SNAPSHOT_META" id)"
}

select_install_esp() {
    local esp_guid="c12a7328-f81f-11d2-ba4b-00a0c93ec93b"
    local -a candidates=()
    local part fstype parttype option index

    [[ -b "$VED_DISK" ]] || return 0

    while read -r part fstype parttype; do
        if [[ "${parttype,,}" == "$esp_guid" || "${fstype,,}" == vfat ||
              "${fstype,,}" == fat32 ]]; then
            candidates+=("$part")
        fi
    done < <(lsblk -nrpo NAME,FSTYPE,PARTTYPE "$VED_DISK" 2>/dev/null)

    ((${#candidates[@]} > 0)) || return 0

    if ((${#candidates[@]} == 1)); then
        VED_ESP="${candidates[0]}"
        info "$(t detected_efi)"
        printf '  %s\n' "$VED_ESP"
        return
    fi

    echo
    info "$(t install_select_esp)"
    echo
    for index in "${!candidates[@]}"; do
        printf '  %d) %s\n' "$((index + 1))" "${candidates[$index]}"
    done
    echo

    while true; do
        option="$(ask "$(t install_select_esp_prompt)" "1")"
        if [[ "$option" =~ ^[0-9]+$ ]] &&
            ((option >= 1 && option <= ${#candidates[@]})); then
            VED_ESP="${candidates[$((option - 1))]}"
            break
        fi
        warn "$(t invalid_selection)"
    done

    info "$(t detected_efi)"
    printf '  %s\n' "$VED_ESP"
}

select_install_source() {
    local option source cached_dir local_option iso_option wim_option
    local -a cached=()

    cached_dir="$(install_cache_dir)"
    if [[ -d "$cached_dir" ]]; then
        while IFS= read -r source; do
            [[ -s "$source" ]] && cached+=("$source")
        done < <(find "$cached_dir" -maxdepth 1 -type f -iname '*.iso' -print 2>/dev/null | sort)
    fi

    echo
    info "$(t install_select_source)"
    if ((${#cached[@]} > 0)); then
        local index=1
        for source in "${cached[@]}"; do
            printf '  %d) %s\n' "$index" "$(t install_source_cached "$source")"
            index=$((index + 1))
        done
        local_option=$index
        iso_option=$((index + 1))
        wim_option=$((index + 2))
        printf '  %d) %s\n' "$local_option" "$(t install_source_local_iso)"
        printf '  %d) %s\n' "$iso_option" "$(t install_source_url)"
        printf '  %d) %s\n' "$wim_option" "$(t install_source_wim)"
        echo

        option="$(ask "$(t select_backend_prompt)" "1")"
        if [[ "$option" =~ ^[0-9]+$ ]] &&
            ((option >= 1 && option < local_option)); then
            VED_INSTALL_SOURCE="${cached[$((option - 1))]}"
        elif [[ "$option" == "$local_option" ]]; then
            source="$(ask "$(t install_iso_prompt)" "")"
            [[ -n "$source" ]] || die "$(t install_source_missing)"
            VED_INSTALL_SOURCE="$source"
        elif [[ "$option" == "$iso_option" ]]; then
            source="$(ask "$(t install_url_prompt)" "")"
            [[ -n "$source" ]] || die "$(t install_source_missing)"
            VED_INSTALL_SOURCE="$source"
        elif [[ "$option" == "$wim_option" ]]; then
            source="$(ask "$(t install_wim_prompt)" "")"
            [[ -n "$source" ]] || die "$(t install_source_missing)"
            VED_INSTALL_WIM="$source"
        else
            die "$(t invalid_option)"
        fi
        return 0
    fi

    printf '  1) %s\n' "$(t install_source_local_iso)"
    printf '  2) %s\n' "$(t install_source_url)"
    printf '  3) %s\n' "$(t install_source_wim)"
    echo

    option="$(ask "$(t select_backend_prompt)" "1")"
    case "$option" in
        1)
            source="$(ask "$(t install_iso_prompt)" "")"
            [[ -n "$source" ]] || die "$(t install_source_missing)"
            VED_INSTALL_SOURCE="$source"
            ;;
        2)
            source="$(ask "$(t install_url_prompt)" "")"
            [[ -n "$source" ]] || die "$(t install_source_missing)"
            VED_INSTALL_SOURCE="$source"
            ;;
        3)
            source="$(ask "$(t install_wim_prompt)" "")"
            [[ -n "$source" ]] || die "$(t install_source_missing)"
            VED_INSTALL_WIM="$source"
            ;;
        *) die "$(t invalid_option)" ;;
    esac
}

accel_text() {
    case "${VED_ACCEL_ACTUAL:-}" in
        kvm) t value_kvm ;;
        tcg) t value_tcg ;;
        '') printf '%s' "$(t auto_value)" ;;
        *) printf '%s' "$VED_ACCEL_ACTUAL" ;;
    esac
}

cpu_total() {
    local total
    total="$(nproc --all 2>/dev/null || getconf _NPROCESSORS_ONLN 2>/dev/null || printf '1')"
    printf '%s' "$total"
}

cpu_available() {
    local available
    available="$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN 2>/dev/null || printf '1')"
    printf '%s' "$available"
}

select_memory() {
    local total_mib available_mib recommended_mib recommended_gib
    local answer

    if [[ -n "$VED_RAM" ]]; then
        if [[ "$VED_RAM" =~ ^[0-9]+$ ]]; then
            VED_RAM="${VED_RAM}M"
        elif [[ "$VED_RAM" =~ ^[1-9][0-9]*[MGmg]$ ]]; then
            VED_RAM="${VED_RAM^^}"
        else
            die "$(t invalid_memory)"
        fi
        return
    fi

    total_mib="$(awk '/MemTotal:/ {printf "%d\n", $2 / 1024}' /proc/meminfo)"
    available_mib="$(awk '/MemAvailable:/ {printf "%d\n", $2 / 1024}' /proc/meminfo)"

    recommended_mib=$((total_mib / 2))
    if ((recommended_mib > 16384)); then
        recommended_mib=16384
    fi
    if ((recommended_mib < 2048)); then
        recommended_mib=2048
    fi
    recommended_gib=$((recommended_mib / 1024))
    if ((recommended_gib < 1)); then
        recommended_gib=1
    fi

    if [[ ! -t 0 ]]; then
        VED_RAM="${recommended_gib}G"
        return
    fi

    echo
    info "$(t system_memory)"
    info "$(t total_memory "$total_mib")"
    info "$(t available_memory "$available_mib")"
    info "$(t recommended_memory "$recommended_gib")"
    echo

    while true; do
        answer="$(ask "$(t select_memory "$recommended_gib")" "${recommended_gib}G")"
        if [[ "$answer" =~ ^[0-9]+[MGmg]$ ]]; then
            VED_RAM="${answer^^}"
            return
        fi
        warn "$(t invalid_memory)"
    done
}

select_cpus() {
    local total available recommended answer
    local recommended_display

    if [[ -n "$VED_CPUS" ]]; then
        if [[ ! "$VED_CPUS" =~ ^[0-9]+$ ]] || ((VED_CPUS < 1)); then
            die "$(t invalid_cpus "$(cpu_total)")"
        fi
        return
    fi

    total="$(cpu_total)"
    available="$(cpu_available)"
    recommended=$((available / 2))
    if ((recommended < 1)); then
        recommended=1
    fi
    if ((recommended > total)); then
        recommended="$total"
    fi
    recommended_display="$recommended"

    if [[ ! -t 0 ]]; then
        VED_CPUS="$recommended"
        return
    fi

    echo
    info "$(t processors)"
    info "$(t total_processors "$total")"
    info "$(t available_processors "$available")"
    info "$(t recommended_processors "$recommended_display")"
    echo

    while true; do
        answer="$(ask "$(t select_cpus "$recommended_display")" "$recommended_display")"
        if [[ "$answer" =~ ^[0-9]+$ ]] &&
            ((answer >= 1 && answer <= total)); then
            VED_CPUS="$answer"
            return
        fi
        warn "$(t invalid_cpus "$total")"
    done
}

select_storage_mode() {
    local option

    if [[ -n "$VED_STORAGE_MODE" ]]; then
        case "$VED_STORAGE_MODE" in
            temp) VED_STORAGE_OPTS=(-snapshot) ;;
            persistent) VED_STORAGE_OPTS=() ;;
        esac
        return
    fi

    if [[ ! -t 0 ]]; then
        VED_STORAGE_MODE="temp"
        VED_STORAGE_OPTS=(-snapshot)
        return
    fi

    echo
    info "$(t storage_mode)"
    printf '  1) %s\n' "$(t temporary_storage)"
    printf '  2) %s\n' "$(t persistent_storage)"
    echo

    option="$(ask "$(t select_storage)" "1")"

    case "$option" in
        1)
            VED_STORAGE_MODE="temp"
            VED_STORAGE_OPTS=(-snapshot)
            info "$(t temporary_selected)"
            ;;
        2)
            VED_STORAGE_MODE="persistent"
            VED_STORAGE_OPTS=()
            info "$(t persistent_selected)"
            warn "$(t persistent_warning)"
            confirm_key confirm_persistent 0 || {
                info "$(t aborted)"
                exit 0
            }
            ;;
        *)
            die "$(t invalid_option)"
            ;;
    esac
}

select_display_mode() {
    if [[ "$VED_DISPLAY_MODE" != "auto" ]]; then
        return
    fi
}

show_configuration() {
    echo
    info "$(t configuration)"
    msg backend_label "$VED_BACKEND"
    if [[ "$VED_BACKEND" == "powershell" ]]; then
        if [[ "$VED_SHELL" == "update" && "$VED_UPDATE_MANUAL" -eq 1 ]]; then
            msg shell_label "$(t shell_update_manual)"
        elif [[ "$VED_SHELL" == "update" && "$VED_UPDATE_AUTO" -eq 1 &&
              "$VED_UPDATE_VM" -eq 1 ]]; then
            msg shell_label "$(t shell_update_auto_vm)"
        elif [[ "$VED_SHELL" == "update" && "$VED_UPDATE_AUTO" -eq 1 ]]; then
            msg shell_label "$(t shell_update_auto)"
        else
            msg shell_label "$(t "shell_$VED_SHELL")"
        fi
        msg windows_drive_label "${VED_WINDOWS_DRIVE}:"
        if [[ "$VED_WINDOWS_WRITE" -eq 1 ]]; then
            msg windows_access_label "$(t windows_rw_value)"
        else
            msg windows_access_label "$(t windows_ro_value)"
        fi
    fi
    if [[ "$VED_BACKEND" == "uefi" ]]; then
        if [[ -n "$VED_BOOT_ENTRY" ]]; then
            msg uefi_entries_label "$VED_BOOT_ENTRY"
        fi
        if [[ "$VED_UEFI_DELETE_WINDOWS" -eq 1 ]]; then
            msg uefi_windows_label "$(t value_enabled)"
        fi
    fi
    if [[ "$VED_BACKEND" == "install" ]]; then
        if [[ -n "$VED_INSTALL_WIM" ]]; then
            msg install_source_label "$VED_INSTALL_WIM"
        else
            msg install_source_label "${VED_INSTALL_SOURCE:-}"
        fi
        if [[ -n "$VED_INSTALL_EDITION" ]]; then
            msg install_edition_label "$VED_INSTALL_EDITION"
        fi
        msg install_target_label "${VED_INSTALL_PARTITION:-}"
        if [[ "$VED_INSTALL_NO_BCD" -eq 1 ]]; then
            msg install_bcd_label "$(t value_disabled)"
        else
            msg install_bcd_label "$(t value_enabled)"
        fi
    fi
    if [[ "$VED_BACKEND" == "install_config" ]]; then
        msg install_target_label "${VED_INSTALL_PARTITION:-}"
        msg install_user_label "${VED_INSTALL_USER:-}"
    fi
    if [[ "$VED_BACKEND" == "snapshot" ]]; then
        msg snapshot_action_label "${VED_SNAPSHOT_ACTION:-}"
        msg snapshot_mode_label "${VED_SNAPSHOT_MODE:-}"
        msg snapshot_target_label "${VED_SNAPSHOT_PARTITION:-}"
        msg snapshot_name_label "${VED_SNAPSHOT_NAME:-}"
        msg snapshot_storage_label "${VED_SNAPSHOT_STORAGE:-$(snapshot_storage_dir)}"
    fi
    if [[ "$VED_BACKEND" == "drivers" ]]; then
        msg drivers_action_label "${VED_DRIVERS_ACTION:-}"
        msg drivers_target_label "${VED_DRIVERS_PARTITION:-}"
        if [[ -n "$VED_DRIVERS_DRIVER_DIR" ]]; then
            msg drivers_dir_label "$VED_DRIVERS_DRIVER_DIR"
        fi
        msg drivers_storage_label "${VED_DRIVERS_STORAGE:-$(drivers_storage_dir)}"
    fi
    if [[ -n "$VED_IMAGE" ]]; then
        msg image_label "$VED_IMAGE"
    fi
    if [[ -n "$VED_DISK" ]]; then
        msg disk_label "$VED_DISK"
    fi
    if [[ -n "$VED_ROOT_PARTITION" ]]; then
        msg partition_label "$VED_ROOT_PARTITION"
    fi
    if [[ -n "$VED_ESP" ]]; then
        msg efi_label "$VED_ESP"
    fi
    if [[ -n "$VED_RAM" ]]; then
        msg ram_label "$VED_RAM"
    fi
    if [[ -n "$VED_CPUS" ]]; then
        msg cpu_label "$VED_CPUS"
    fi
    if [[ -n "$VED_STORAGE_MODE" ]]; then
        msg storage_label "$VED_STORAGE_MODE"
    fi
    if [[ "$VED_BACKEND" == "qemu" ]]; then
        local planned="${VED_DISPLAY_PLANNED_MODE:-$VED_DISPLAY_MODE}"
        msg accel_label "$(accel_text)"
        msg display_label "$planned"
        if [[ "$planned" == *-gl ]]; then
            msg gl_label "$(t value_enabled)"
            if [[ -n "${VED_DISPLAY_PLANNED_NODE:-}" ]]; then
                msg render_label "$VED_DISPLAY_PLANNED_NODE"
            fi
        else
            msg gl_label "$(t value_disabled)"
        fi
        msg guest_label "$VED_GUEST_OS"
        msg arch_label "$VED_ARCH"
        msg network_label "$VED_NETWORK"
        if ((${#VED_USB_SUMMARY[@]} > 0)); then
            local usb_list
            usb_list="$(printf '%s, ' "${VED_USB_SUMMARY[@]}")"
            msg usb_label "${usb_list%, }"
        fi
        if [[ "$VED_SECURE_BOOT" -eq 1 ]]; then
            msg secure_boot_label "$(t yes_value)"
        fi
    fi
    if [[ "$VED_BACKEND" != "qemu" && "$VED_SESSION" != "auto" ]]; then
        msg session_label "$(t "session_${VED_SESSION}")"
        if session_is_graphical && [[ "$VED_GUI_TARGET" != "auto" ]]; then
            msg gui_label "$(t "gui_target_${VED_GUI_TARGET}")"
        fi
    fi
    if [[ "$VED_GRAPHICAL" -eq 1 ]]; then
        msg graphical_label "$(t yes_value)"
    fi
    msg tmp_label "$VED_VM_DIR"
    echo
}
