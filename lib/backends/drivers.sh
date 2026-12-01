# Windows driver audit and local driver staging backend.
#
# The audit is intentionally heuristic: it matches Linux hardware IDs against
# the INF files present in the offline Windows DriverStore. It never claims to
# replace Windows Device Manager; use the staged pnputil script for the final
# installation during the next Windows boot.

: "${VED_DRIVERS_ACTION:=}"
: "${VED_DRIVERS_PARTITION:=}"
: "${VED_DRIVERS_STORAGE:=}"
: "${VED_DRIVERS_DRIVER_DIR:=}"
: "${VED_DRIVERS_LIST:=0}"
: "${VED_DRIVERS_STORAGE_DIR:=}"
: "${VED_DRIVERS_SYSFS:=/sys}"
: "${VED_DRIVERS_REPORT:=}"
: "${VED_DRIVERDEX_REPORT:=}"
: "${VED_DRIVERDEX_CACHE:=}"
: "${VED_DRIVERDEX_OUTPUT:=}"
: "${VED_DRIVERDEX_MAX_CANDIDATES:=10}"
: "${VED_DRIVERDEX_REFRESH:=0}"
: "${VED_DRIVERDEX_SEARCH_ONLY:=0}"
: "${VED_DRIVERDEX_DOWNLOAD_ONLY:=0}"
: "${VED_DRIVERDEX_START:=0}"
: "${VED_DRIVERDEX_END:=}"

declare -ga VED_DRIVERS_HARDWARE_IDS=()
declare -ga VED_DRIVERS_BASE_IDS=()
declare -gA VED_DRIVERS_INSTALLED_IDS=()
declare -gA VED_DRIVERS_LOCAL_IDS=()
VED_DRIVERS_STAGED_PATH=""
VED_DRIVERDEX_EXTRACT_DIR=""
VED_DRIVERDEX_ALL_FILE=""

drivers_storage_dir() {
    local user_home="${HOME:-/root}"

    if [[ -n "${SUDO_USER:-}" && "$SUDO_USER" != "root" ]]; then
        user_home="$(getent passwd "$SUDO_USER" 2>/dev/null | cut -d: -f6 || true)"
        [[ -n "$user_home" ]] || user_home="${HOME:-/root}"
    fi

    printf '%s' "${VED_DRIVERS_STORAGE:-$user_home/.local/share/ved/windows/drivers}"
}

drivers_prepare_storage() {
    VED_DRIVERS_STORAGE_DIR="$(drivers_storage_dir)"
    mkdir -p "$VED_DRIVERS_STORAGE_DIR" ||
        die "$(t drivers_storage_failed "$VED_DRIVERS_STORAGE_DIR")"
}

drivers_report_files() {
    # DriverDex results also live here; only audit reports are valid inputs.
    find "$VED_DRIVERS_STORAGE_DIR" -maxdepth 1 -name '*-drivers*.txt' -type f \
        -printf '%f\n' 2>/dev/null | sort -r || true
}

drivers_list_reports() {
    local -a files=()
    local file path size created

    drivers_prepare_storage
    mapfile -t files < <(drivers_report_files)
    if ((${#files[@]} == 0)); then
        info "$(t drivers_list_empty "$VED_DRIVERS_STORAGE_DIR")"
        return 0
    fi

    info "$(t drivers_list_title "$VED_DRIVERS_STORAGE_DIR")"
    info "$(t drivers_list_header)"
    for file in "${files[@]}"; do
        path="$VED_DRIVERS_STORAGE_DIR/$file"
        size="$(stat -c %s "$path" 2>/dev/null || printf '0')"
        created="$(stat -c %y "$path" 2>/dev/null || printf '-')"
        printf '  %-34s %10s %s\n' "$file" "$size" "$created"
    done
}

drivers_generate_report_id() {
    local base candidate suffix=0

    base="$(date +%Y%m%d-%H%M%S-drivers)"
    candidate="$base"
    while [[ -e "$VED_DRIVERS_STORAGE_DIR/$candidate.txt" ]]; do
        suffix=$((suffix + 1))
        candidate="$base-$suffix"
    done
    printf '%s' "$candidate"
}

drivers_normalize_id() {
    local id="${1//[[:space:]]/}"

    id="${id^^}"
    id="${id%,}"
    id="${id%;}"
    id="${id%\"}"
    id="${id%\%}"
    printf '%s' "$id"
}

drivers_parse_modalias() {
    local modalias="$1" vendor device sub_vendor sub_device revision

    case "$modalias" in
        pci:v*)
            if [[ "$modalias" =~ ^pci:v([0-9A-Fa-f]{8})d([0-9A-Fa-f]{8})sv([0-9A-Fa-f]{8})sd([0-9A-Fa-f]{8})bc([0-9A-Fa-f]{2})sc([0-9A-Fa-f]{2})i([0-9A-Fa-f]{2})$ ]]; then
                vendor="${BASH_REMATCH[1]: -4}"
                device="${BASH_REMATCH[2]: -4}"
                sub_vendor="${BASH_REMATCH[3]: -4}"
                sub_device="${BASH_REMATCH[4]: -4}"
                revision="${BASH_REMATCH[7]}"
                printf '%s\n' "PCI\\VEN_${vendor}&DEV_${device}"
                if [[ "$sub_vendor" != "0000" || "$sub_device" != "0000" ]]; then
                    printf '%s\n' \
                        "PCI\\VEN_${vendor}&DEV_${device}&SUBSYS_${sub_device}${sub_vendor}"
                fi
                printf '%s\n' "PCI\\VEN_${vendor}&DEV_${device}&REV_${revision}"
            fi
            ;;
        usb:v*)
            if [[ "$modalias" =~ ^usb:v([0-9A-Fa-f]{4})p([0-9A-Fa-f]{4})d([0-9A-Fa-f]{4}) ]]; then
                vendor="${BASH_REMATCH[1]}"
                device="${BASH_REMATCH[2]}"
                revision="${BASH_REMATCH[3]}"
                printf '%s\n' "USB\\VID_${vendor}&PID_${device}"
                printf '%s\n' "USB\\VID_${vendor}&PID_${device}&REV_${revision}"
            fi
            ;;
        hid:b*)
            if [[ "$modalias" =~ ^hid:b([0-9A-Fa-f]{4})g([0-9A-Fa-f]{4})v([0-9A-Fa-f]{8})p([0-9A-Fa-f]{8}) ]]; then
                vendor="${BASH_REMATCH[3]: -4}"
                device="${BASH_REMATCH[4]: -4}"
                printf '%s\n' "HID\\VID_${vendor}&PID_${device}"
            fi
            ;;
        acpi:*)
            modalias="${modalias#acpi:}"
            modalias="${modalias%%:*}"
            modalias="${modalias^^}"
            if [[ -n "$modalias" ]]; then
                printf '%s\n' "ACPI\\${modalias}"
            fi
            ;;
    esac
}

drivers_fallback_hardware() {
    local line vendor device

    # sysfs is authoritative; these commands are only a fallback for systems
    # where /sys/bus is restricted or unavailable.
    if have lspci; then
        while IFS= read -r line; do
            [[ "$line" =~ \[([0-9A-Fa-f]{4}):([0-9A-Fa-f]{4})\] ]] || continue
            vendor="${BASH_REMATCH[1]^^}"
            device="${BASH_REMATCH[2]^^}"
            printf 'PCI\\VEN_%s&DEV_%s\n' "$vendor" "$device"
        done < <(lspci -nn 2>/dev/null)
    fi
    if have lsusb; then
        while IFS= read -r line; do
            [[ "$line" =~ ID[[:space:]]+([0-9A-Fa-f]{4}):([0-9A-Fa-f]{4}) ]] || continue
            vendor="${BASH_REMATCH[1]^^}"
            device="${BASH_REMATCH[2]^^}"
            printf 'USB\\VID_%s&PID_%s\n' "$vendor" "$device"
        done < <(lsusb 2>/dev/null)
    fi
}

drivers_scan_hardware() {
    local bus dir file modalias ids

    ids="$(
        {
            for bus in pci usb hid acpi; do
                dir="$VED_DRIVERS_SYSFS/bus/$bus/devices"
                [[ -d "$dir" ]] || continue
                # Bus device entries are symlinks into /sys/devices. Globbing
                # follows those symlinks without recursively walking sysfs.
                for file in "$dir"/*/modalias; do
                    [[ -f "$file" ]] || continue
                    IFS= read -r modalias <"$file" 2>/dev/null || continue
                    drivers_parse_modalias "$modalias"
                done
            done
        } | sort -u
    )"

    if [[ -n "$ids" ]]; then
        printf '%s\n' "$ids"
    else
        drivers_fallback_hardware | sort -u
    fi
}

drivers_system_info() {
    local vendor product

    IFS= read -r vendor < /sys/class/dmi/id/sys_vendor 2>/dev/null || vendor=""
    IFS= read -r product < /sys/class/dmi/id/product_name 2>/dev/null || product=""
    if [[ -z "$vendor" && -z "$product" ]]; then
        printf '%s' "$(uname -m)"
    else
        printf '%s %s' "$vendor" "$product"
    fi
}

drivers_base_id() {
    local id="$1" first second

    case "$id" in
        PCI\\*|USB\\*|HID\\*)
            IFS='&' read -r first second _ <<<"$id"
            printf '%s&%s' "$first" "$second"
            ;;
        *)
            printf '%s' "$id"
            ;;
    esac
}

drivers_inf_text() {
    local inf="$1" bytes encoding

    bytes="$(head -c 2 "$inf" 2>/dev/null | od -An -tx1 | tr -d ' \n')"
    if [[ "$bytes" == "fffe" || "$bytes" == *00 ]]; then
        encoding="UTF-16LE"
    elif [[ "$bytes" == "feff" || "$bytes" == 00* ]]; then
        encoding="UTF-16BE"
    else
        cat "$inf"
        return 0
    fi

    if have iconv; then
        iconv -f "$encoding" -t UTF-8 "$inf" 2>/dev/null
    else
        # Without iconv, dropping NUL bytes still recovers ASCII hardware IDs.
        tr -d '\000' <"$inf"
    fi
}

drivers_inf_ids() {
    local inf="$1"

    [[ -r "$inf" ]] || return 0
    drivers_inf_text "$inf" |
        sed -e 's/;.*$//' |
        grep -aEio '(pci|usb|acpi|hid)\\[A-Za-z0-9_&.-]+' 2>/dev/null |
        tr '[:lower:]' '[:upper:]' |
        sed -e 's/[,;"%]*$//' |
        sort -u
}

drivers_collect_ids() {
    local root="$1" file

    [[ -d "$root" ]] || return 0
    while IFS= read -r -d '' file; do
        drivers_inf_ids "$file"
    done < <(find "$root" -type f -iname '*.inf' -print0 2>/dev/null) | sort -u
}

drivers_driverstore_dir() {
    local mount="$1" dir

    for dir in \
        "$mount/Windows/System32/DriverStore/FileRepository" \
        "$mount/windows/system32/DriverStore/FileRepository"; do
        if [[ -d "$dir" ]]; then
            printf '%s' "$dir"
            return 0
        fi
    done
    return 1
}

drivers_build_inventory() {
    local mount="$1" driver_dir="${2:-}" store id base
    local -A seen_base=()

    VED_DRIVERS_HARDWARE_IDS=()
    VED_DRIVERS_BASE_IDS=()
    VED_DRIVERS_INSTALLED_IDS=()
    VED_DRIVERS_LOCAL_IDS=()

    mapfile -t VED_DRIVERS_HARDWARE_IDS < <(drivers_scan_hardware)
    for id in "${VED_DRIVERS_HARDWARE_IDS[@]}"; do
        base="$(drivers_base_id "$id")"
        [[ -n "$base" ]] || continue
        [[ -n "${seen_base[$base]:-}" ]] && continue
        seen_base["$base"]=1
        VED_DRIVERS_BASE_IDS+=("$base")
    done

    store="$(drivers_driverstore_dir "$mount" || true)"
    if [[ -z "$store" ]]; then
        warn "$(t drivers_driverstore_missing "$mount")"
    else
        while IFS= read -r id; do
            [[ -n "$id" ]] || continue
            VED_DRIVERS_INSTALLED_IDS["$id"]=1
        done < <(drivers_collect_ids "$store")
    fi

    if [[ -n "$driver_dir" && -d "$driver_dir" ]]; then
        while IFS= read -r id; do
            [[ -n "$id" ]] || continue
            VED_DRIVERS_LOCAL_IDS["$id"]=1
        done < <(drivers_collect_ids "$driver_dir")
    fi
}

drivers_base_installed() {
    local base="$1" id

    if [[ -n "${VED_DRIVERS_INSTALLED_IDS[$base]:-}" ]]; then
        return 0
    fi
    for id in "${VED_DRIVERS_HARDWARE_IDS[@]}"; do
        if [[ "$(drivers_base_id "$id")" == "$base" &&
              -n "${VED_DRIVERS_INSTALLED_IDS[$id]:-}" ]]; then
            return 0
        fi
    done
    return 1
}

drivers_base_local() {
    local base="$1" id

    if [[ -n "${VED_DRIVERS_LOCAL_IDS[$base]:-}" ]]; then
        return 0
    fi
    for id in "${VED_DRIVERS_HARDWARE_IDS[@]}"; do
        if [[ "$(drivers_base_id "$id")" == "$base" &&
              -n "${VED_DRIVERS_LOCAL_IDS[$id]:-}" ]]; then
            return 0
        fi
    done
    return 1
}

drivers_write_report() {
    local mount="$1" id report system base status
    local total=0 installed=0 covered=0 missing=0

    id="$(drivers_generate_report_id)"
    report="$VED_DRIVERS_STORAGE_DIR/$id.txt"
    system="$(drivers_system_info)"
    total="${#VED_DRIVERS_BASE_IDS[@]}"

    {
        printf '%s\n' "$(t drivers_report_title)"
        printf '%s\n' "$(t drivers_report_created_at "$(date -Is)")"
        printf '%s\n' "$(t drivers_report_target "$VED_DRIVERS_PARTITION")"
        printf '%s\n' "$(t drivers_report_system "$system")"
        printf '\n'
        printf '%s\n' "$(t drivers_report_header)"
        for base in "${VED_DRIVERS_BASE_IDS[@]}"; do
            if drivers_base_installed "$base"; then
                status="$(t drivers_report_status_installed)"
                installed=$((installed + 1))
            elif [[ -n "$VED_DRIVERS_DRIVER_DIR" ]] && drivers_base_local "$base"; then
                status="$(t drivers_report_status_covered)"
                covered=$((covered + 1))
            else
                status="$(t drivers_report_status_missing)"
                missing=$((missing + 1))
            fi
            printf '  %-40s %s\n' "$base" "$status"
        done
        printf '\n'
        printf '%s\n' "$(t drivers_report_summary "$total" "$installed" \
            "$covered" "$missing")"
        if [[ -n "$VED_DRIVERS_DRIVER_DIR" ]]; then
            printf '%s\n' "$(t drivers_report_local_dir "$VED_DRIVERS_DRIVER_DIR")"
        fi
    } >"$report" || die "$(t drivers_storage_failed "$report")"

    VED_DRIVERS_REPORT="$report"
    info "$(t drivers_report_created "$report" "$missing" "$total")"
}

drivers_assert_partition() {
    [[ -b "$VED_DRIVERS_PARTITION" ]] ||
        die "$(t drivers_partition_invalid "$VED_DRIVERS_PARTITION")"
}

drivers_assert_driver_dir() {
    [[ -d "$VED_DRIVERS_DRIVER_DIR" ]] ||
        die "$(t drivers_dir_invalid "$VED_DRIVERS_DRIVER_DIR")"
}

drivers_mount_partition() {
    local writable="$1" target="$VED_RUN_DIR/windows-drivers"
    local old_write="$VED_WINDOWS_WRITE"

    VED_WINDOWS_WRITE="$writable"
    windows_mount_partition "$VED_DRIVERS_PARTITION" "$target"
    VED_WINDOWS_WRITE="$old_write"
    VED_DRIVERS_MOUNT="$VED_WINDOWS_MOUNT"
}

drivers_scan() {
    local mount

    drivers_assert_partition
    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        info "$(t dry_run)"
        print_command mount -o ro "$VED_DRIVERS_PARTITION" \
            "$VED_RUN_DIR/windows-drivers"
        print_command tee "$VED_RUN_DIR/windows-drivers-report.txt"
        return 0
    fi

    drivers_prepare_storage
    info "$(t drivers_scanning "$VED_DRIVERS_PARTITION")"
    drivers_mount_partition 0
    mount="$VED_DRIVERS_MOUNT"
    drivers_build_inventory "$mount" "$VED_DRIVERS_DRIVER_DIR"
    drivers_write_report "$mount"
}

drivers_inf_covers_missing() {
    local inf="$1" id base wanted
    local -a ids=()

    mapfile -t ids < <(drivers_inf_ids "$inf")
    for id in "${ids[@]}"; do
        base="$(drivers_base_id "$id")"
        for wanted in "${VED_DRIVERS_BASE_IDS[@]}"; do
            [[ "$base" == "$wanted" ]] || continue
            if ! drivers_base_installed "$wanted"; then
                return 0
            fi
        done
    done
    return 1
}

drivers_matching_infs() {
    local dir="$1" inf

    while IFS= read -r -d '' inf; do
        if drivers_inf_covers_missing "$inf"; then
            printf '%s\n' "$inf"
        fi
    done < <(find "$dir" -type f -iname '*.inf' -print0 2>/dev/null)
}

drivers_confirm_install() {
    local count="$1" answer

    if [[ "$VED_ASSUME_YES" -eq 1 ]]; then
        return 0
    fi
    answer="$(ask "$(t drivers_install_prompt "$count" "$VED_DRIVERS_DRIVER_DIR")" "n")"
    case "$answer" in
        y|yes|s|si|sí) return 0 ;;
        *) return 1 ;;
    esac
}

drivers_write_firstboot_script() {
    local mount="$1" id="$2" scripts script setup_complete

    scripts="$mount/Windows/Setup/Scripts"
    mkdir -p "$scripts" || die "$(t drivers_install_script_failed "$scripts")"
    script="$scripts/ved-drivers.cmd"

    {
        printf '@echo off\r\n'
        printf 'setlocal\r\n'
        printf 'echo Installing staged Windows drivers with pnputil...\r\n'
        printf 'for /R "%%WINDIR%%\\VED\\Drivers\\%s" %%%%I in (*.inf) do (\r\n' "$id"
        printf '    echo Adding %%%%I\r\n'
        printf '    pnputil /add-driver "%%%%I" /install\r\n'
        printf ')\r\n'
        printf 'endlocal\r\n'
        printf 'exit /b 0\r\n'
    } >"$script" || die "$(t drivers_install_script_failed "$script")"

    setup_complete="$scripts/SetupComplete.cmd"
    if [[ -f "$setup_complete" ]]; then
        if ! grep -Fqi 'ved-drivers.cmd' "$setup_complete"; then
            printf '\r\ncall "%%~dp0ved-drivers.cmd"\r\nexit /b 0\r\n' \
                >>"$setup_complete" ||
                die "$(t drivers_install_script_failed "$setup_complete")"
        fi
    else
        {
            printf '@echo off\r\n'
            printf 'call "%%~dp0ved-drivers.cmd"\r\n'
            printf 'exit /b 0\r\n'
        } >"$setup_complete" ||
            die "$(t drivers_install_script_failed "$setup_complete")"
    fi
    sed -i -e 's/\r$//' -e 's/$/\r/' "$setup_complete" ||
        die "$(t drivers_install_script_failed "$setup_complete")"
}

drivers_write_runonce() {
    local mount="$1" config hive reg command escaped

    have reged || die "$(t drivers_reged_missing)"
    config="$mount/Windows/System32/config"
    hive="$config/SYSTEM"
    [[ -f "$hive" ]] || die "$(t drivers_hive_missing "$config")"
    reg="$VED_RUN_DIR/drivers-runonce.reg"
    command="cmd.exe /c \"%WINDIR%\\Setup\\Scripts\\ved-drivers.cmd\""
    escaped="${command//\\/\\\\}"
    escaped="${escaped//\"/\\\"}"

    {
        printf 'Windows Registry Editor Version 5.00\r\n\r\n'
        printf '[HKEY_LOCAL_MACHINE\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\RunOnce]\r\n'
        printf '"VEDDrivers"="%s"\r\n' "$escaped"
    } >"$reg" || die "$(t drivers_reg_failed "$reg")"

    install_reged_import "$hive" 'HKEY_LOCAL_MACHINE\SOFTWARE' "$reg"
}

# Copies a directory with INF packages into Windows and queues pnputil for the
# next boot. Returns 1 (instead of dying) when no INF matches a missing device,
# so DriverDex can try the next downloaded candidate.
drivers_stage_directory() {
    local source="$1" mount="$2" id="$3" confirm="$4"
    local stage script dir_real mount_real
    local -a infs=()

    VED_DRIVERS_STAGED_PATH=""
    dir_real="$(readlink -f -- "$source")"
    mount_real="$(readlink -f -- "$mount")"
    if [[ "$dir_real" == "$mount_real" || "$dir_real" == "$mount_real/"* ]]; then
        die "$(t drivers_dir_conflict "$source")"
    fi

    drivers_build_inventory "$mount" "$source"
    mapfile -t infs < <(drivers_matching_infs "$source")
    if ((${#infs[@]} == 0)); then
        info "$(t drivers_install_no_match)"
        return 1
    fi

    if [[ "$confirm" == "1" ]]; then
        drivers_confirm_install "${#infs[@]}" || {
            info "$(t drivers_install_cancelled)"
            return 1
        }
    fi

    stage="$mount/Windows/VED/Drivers/$id"
    mkdir -p "$stage" || die "$(t drivers_install_copy_failed "$stage")"
    cp -a -- "$source/." "$stage/" ||
        die "$(t drivers_install_copy_failed "$stage")"

    drivers_write_firstboot_script "$mount" "$id"
    script="$mount/Windows/Setup/Scripts/ved-drivers.cmd"
    drivers_write_runonce "$mount"

    sync
    info "$(t drivers_install_done "$stage" "$script")"
    VED_DRIVERS_STAGED_PATH="$stage"
}

drivers_install() {
    local mount id

    drivers_assert_partition
    drivers_assert_driver_dir
    info "$(t drivers_install_starting "$VED_DRIVERS_DRIVER_DIR")"

    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        id="$(date +%Y%m%d-%H%M%S-drivers)"
        info "$(t dry_run)"
        print_command mount -o rw "$VED_DRIVERS_PARTITION" \
            "$VED_RUN_DIR/windows-drivers"
        print_command cp -a "$VED_DRIVERS_DRIVER_DIR/." \
            "$VED_RUN_DIR/windows-drivers/Windows/VED/Drivers/$id/"
        print_command reged -C -I \
            "$VED_RUN_DIR/windows-drivers/Windows/System32/config/SYSTEM" \
            'HKEY_LOCAL_MACHINE\SOFTWARE' "$VED_RUN_DIR/drivers-runonce.reg"
        return 0
    fi

    drivers_prepare_storage
    id="$(drivers_generate_report_id)"
    drivers_mount_partition 1
    mount="$VED_DRIVERS_MOUNT"

    drivers_stage_directory "$VED_DRIVERS_DRIVER_DIR" "$mount" "$id" 1 ||
        return 0
    [[ -n "$VED_DRIVERS_STAGED_PATH" ]] || return 0
    return 0
}

# ---------------------------------------------------------------------------
# DriverDex discovery, verified download and next-boot staging
# ---------------------------------------------------------------------------

DRIVERDEX_INDEX_URL="https://raw.githubusercontent.com/driverdex/driverdex/main/drivedex_index.json"
DRIVERDEX_MANIFEST_BASE="https://raw.githubusercontent.com/driverdex/driverdex/main/"
DRIVERDEX_USER_AGENT="VED-DriverDiscovery/1.0"

drivers_driverdex_cache_dir() {
    local user_home="${HOME:-/root}"

    if [[ -n "${SUDO_USER:-}" && "$SUDO_USER" != "root" ]]; then
        user_home="$(getent passwd "$SUDO_USER" 2>/dev/null | cut -d: -f6 || true)"
        [[ -n "$user_home" ]] || user_home="${HOME:-/root}"
    fi
    printf '%s' "${VED_DRIVERDEX_CACHE:-$user_home/.cache/ved/driverdex}"
}

drivers_driverdex_output_dir() {
    printf '%s' "${VED_DRIVERDEX_OUTPUT:-${VED_DRIVERS_STORAGE_DIR:-$(drivers_storage_dir)}/downloads}"
}

drivers_safe_name() {
    printf '%s' "$1" | sed -E 's/[^A-Za-z0-9._-]+/_/g'
}

drivers_url_encode_path() {
    printf '%s' "$1" | sed \
        -e 's/%/%25/g' \
        -e 's/ /%20/g' \
        -e 's/#/%23/g' \
        -e 's/?/%3F/g'
}

drivers_sevenzip_bin() {
    local command_name
    for command_name in 7z 7za 7zz; do
        if have "$command_name"; then
            printf '%s' "$command_name"
            return 0
        fi
    done
    return 1
}

drivers_require_driverdex_deps() {
    have jq || die "$(t drivers_jq_missing)"
    have sha256sum || die "$(t drivers_sha256sum_missing)"
    if ! have curl && ! have wget; then
        die "$(t drivers_http_missing)"
    fi
    if [[ "$VED_DRIVERDEX_SEARCH_ONLY" -eq 0 ]]; then
        drivers_sevenzip_bin >/dev/null ||
            die "$(t drivers_7z_missing)"
        if [[ "$VED_DRIVERDEX_DOWNLOAD_ONLY" -eq 0 ]]; then
            have reged || die "$(t drivers_reged_missing)"
        fi
    fi
}

drivers_http_fetch() {
    local url="$1" destination="$2" temporary
    local -a curl_args=() wget_args=()

    temporary="$destination.part"
    mkdir -p "$(dirname -- "$destination")" ||
        die "$(t drivers_storage_failed "$destination")"

    if have curl; then
        curl_args=(-fL --retry 3 --connect-timeout 30 --max-time 900
            -A "$DRIVERDEX_USER_AGENT" -o "$temporary")
        if [[ -t 2 ]]; then
            curl_args+=(--progress-bar)
        else
            curl_args+=(-sS)
        fi
        curl "${curl_args[@]}" "$url" || return 1
    elif have wget; then
        wget_args=(-q -O "$temporary" --timeout=120 --tries=3
            --user-agent="$DRIVERDEX_USER_AGENT")
        if [[ -t 2 ]]; then
            wget_args+=(--show-progress)
        fi
        wget "${wget_args[@]}" "$url" || return 1
    else
        return 1
    fi

    mv -f "$temporary" "$destination" || return 1
    return 0
}

drivers_json_fetch() {
    local url="$1" destination="$2" refresh="$3"

    if [[ "$refresh" -eq 0 && -f "$destination" ]] &&
        jq empty "$destination" >/dev/null 2>&1; then
        return 0
    fi
    drivers_http_fetch "$url" "$destination" || return 1
    jq empty "$destination" >/dev/null 2>&1 || return 1
    return 0
}

drivers_driverdex_load_shards() {
    local cache index_file all_file filename url destination
    local i driver_count total
    local -a shards=() manifests=()

    VED_DRIVERDEX_ALL_FILE=""
    cache="$(drivers_driverdex_cache_dir)"
    mkdir -p "$cache" || die "$(t drivers_storage_failed "$cache")"
    index_file="$cache/drivedex_index.json"

    info "$(t drivers_driverdex_loading_index)"
    drivers_json_fetch "$DRIVERDEX_INDEX_URL" "$index_file" \
        "$VED_DRIVERDEX_REFRESH" || die "$(t drivers_driverdex_index_failed)"
    mapfile -t shards < <(jq -r \
        '.manifest_shards[]? | select(.active != false) | .filename' \
        "$index_file" 2>/dev/null)
    ((${#shards[@]} > 0)) ||
        die "$(t drivers_driverdex_index_failed)"

    total="${#shards[@]}"
    for i in "${!shards[@]}"; do
        filename="${shards[$i]}"
        [[ -n "$filename" ]] || continue
        url="$DRIVERDEX_MANIFEST_BASE$(drivers_url_encode_path "$filename")"
        destination="$cache/$filename"
        if [[ "$VED_DRIVERDEX_REFRESH" -eq 0 && -f "$destination" ]] &&
            jq empty "$destination" >/dev/null 2>&1; then
            info "$(t drivers_driverdex_manifest_cached \
                "$((i + 1))" "$total" "$filename")"
        else
            info "$(t drivers_driverdex_manifest_download \
                "$((i + 1))" "$total" "$filename")"
        fi
        if drivers_json_fetch "$url" "$destination" \
            "$VED_DRIVERDEX_REFRESH"; then
            manifests+=("$destination")
        else
            warn "$(t drivers_driverdex_manifest_failed "$filename")"
        fi
    done
    ((${#manifests[@]} > 0)) ||
        die "$(t drivers_driverdex_index_failed)"

    info "$(t drivers_driverdex_preparing_index)"
    all_file="$cache/all-drivers.json"
    jq -s '[.[] | .drivers[]? | select(.enabled != false)]' \
        "${manifests[@]}" >"$all_file.part" ||
        die "$(t drivers_driverdex_index_failed)"
    mv -f "$all_file.part" "$all_file" ||
        die "$(t drivers_driverdex_index_failed)"
    driver_count="$(jq 'length' "$all_file" 2>/dev/null || printf '?')"
    info "$(t drivers_driverdex_index_ready "$driver_count")"
    VED_DRIVERDEX_ALL_FILE="$all_file"
}

# Match a catalog stream against the missing hardware IDs. The catalog is
# emitted by jq as one metadata line per driver followed by its normalized
# hardware and compatible IDs. Indexing target prefixes in awk avoids the
# expensive 22k-driver x 84-target cross product that jq cannot handle well.
drivers_driverdex_match_catalog() {
    local targets_file="$1" progress_format="$2"

    awk -F '\t' -v targets_file="$targets_file" \
        -v progress_format="$progress_format" '
        BEGIN {
            FS = "\t"
            OFS = "\t"
            candidate_count = 0
            seen = 0
            total = 0
            while ((getline line < targets_file) > 0) {
                sub(/\r$/, "", line)
                if (line == "") continue
                sub(/[[:space:]]+$/, "", line)
                gsub("/", "\\", line)
                line = toupper(line)
                if (line in target_exact) continue
                target_exact[line] = 1

                part_count = split(line, parts, "&")
                prefix = parts[1]
                for (i = 2; i <= part_count; i++) {
                    if (prefix in target_ancestor) {
                        target_ancestor[prefix] = \
                            target_ancestor[prefix] SUBSEP line
                    } else {
                        target_ancestor[prefix] = line
                    }
                    prefix = prefix "&" parts[i]
                }
            }
            close(targets_file)
            current_index = ""
        }

        function add_score(target, score) {
            if (!(target in best) || score > best[target])
                best[target] = score
        }

        function note_id(id, kind,    n, parts, i, prefix, list, count, j) {
            gsub("/", "\\", id)
            id = toupper(id)
            if (kind == "H") {
                if (id in target_exact) add_score(id, 100)
                n = split(id, parts, "&")
                prefix = parts[1]
                for (i = 2; i <= n; i++) {
                    if (prefix in target_exact) add_score(prefix, 80)
                    prefix = prefix "&" parts[i]
                }
                if (id in target_ancestor) {
                    count = split(target_ancestor[id], list, SUBSEP)
                    for (j = 1; j <= count; j++) add_score(list[j], 75)
                }
            } else {
                if (id in target_exact) add_score(id, 90)
                n = split(id, parts, "&")
                prefix = parts[1]
                for (i = 2; i <= n; i++) {
                    if (prefix in target_exact) add_score(prefix, 70)
                    prefix = prefix "&" parts[i]
                }
                if (id in target_ancestor) {
                    count = split(target_ancestor[id], list, SUBSEP)
                    for (j = 1; j <= count; j++) add_score(list[j], 65)
                }
            }
        }

        function flush_driver(    target) {
            if (current_index == "") return
            for (target in best) {
                print target, best[target], current_version, \
                    current_driver, current_pack, current_provider, \
                    current_json
                candidate_count++
                delete best[target]
            }
        }

        $1 == "T" {
            total = $2 + 0
            step = int(total / 10)
            if (step < 1) step = 1
            next
        }

        $1 == "M" {
            flush_driver()
            seen++
            if (total > 0 && (seen % step == 0 || seen == total)) {
                printf progress_format "\n", seen, total, candidate_count \
                    > "/dev/stderr"
            }
            current_index = $2
            current_version = $3
            current_driver = $4
            current_pack = $5
            current_provider = $6
            current_json = $7
            next
        }

        $1 == "I" {
            note_id($4, $3)
            next
        }

        END {
            flush_driver()
        }
    '
}

drivers_default_report() {
    local file

    VED_DRIVERS_STORAGE_DIR="$(drivers_storage_dir)"
    file="$(drivers_report_files 2>/dev/null | head -n1 || true)"
    [[ -n "$file" ]] || die "$(t drivers_report_missing)"
    printf '%s' "$VED_DRIVERS_STORAGE_DIR/$file"
}

drivers_driverdex_missing_ids() {
    local report="$1" destination="$2"

    [[ -r "$report" ]] || die "$(t drivers_report_missing "$report")"
    sed -nE \
        's/^[[:space:]]*((ACPI|PCI|USB|HID)\\[^[:space:]]+)[[:space:]]+(FALTA|MISSING)([[:space:]]|$).*/\1/p' \
        "$report" |
        awk '!seen[$0]++ { print }' >"$destination" ||
        die "$(t drivers_report_missing "$report")"
}

drivers_driverdex_prepare_candidates() {
    local all_file="$1" ids_file="$2" destination="$3"

    jq -r '
        def flat: gsub("[\t\n\r]"; " ");
        . as $drivers |
        (["T", ($drivers | length | tostring)] | join("\t")),
        ($drivers | to_entries[] |
            .key as $idx |
            .value as $d |
            ($d.hwids // []) as $h |
            ($d.compatible_ids // []) as $c |
            (["M", ($idx | tostring),
              ($d.version // "" | flat),
              ($d.id // "" | flat),
              ($d.pack // "" | flat),
              ($d.provider // "" | flat),
              ($d | tojson)] | join("\t")),
            ($h[] | ["I", ($idx | tostring), "H", .] | join("\t")),
            ($c[] | ["I", ($idx | tostring), "C", .] | join("\t")))
    ' "$all_file" 2>/dev/null |
        drivers_driverdex_match_catalog \
            "$ids_file" "$(t drivers_driverdex_search_progress)" |
        LC_ALL=C sort -t $'\t' -k1,1 -k2,2nr -k3,3 |
        awk -F'\t' -v max="$VED_DRIVERDEX_MAX_CANDIDATES" \
            'BEGIN { OFS="\t" }
             $1 != previous { count=0; previous=$1 }
             max == 0 || count < max { print; count++ }' >"$destination" ||
        die "$(t drivers_driverdex_search_failed)"
}

drivers_driverdex_part_fields() {
    jq -r '
        if ((.parts // []) | length) > 0 then
            .parts[] |
            [ ((.part_num // 0) | tostring),
              (.filename // ""),
              (.url // ""),
              (.sha256 // ""),
              ((.size_bytes // "") | tostring) ] | join("\t")
        elif (.zip // "") != "" then
            ["1", (.zip | sub("^.*/"; "")), .zip, "", ""] | join("\t")
        else empty end
    ' <<<"$1" 2>/dev/null |
        LC_ALL=C sort -t $'\t' -k1,1n
}

drivers_file_hash() {
    sha256sum -- "$1" 2>/dev/null | awk '{ print $1 }'
}

drivers_driverdex_download_part() {
    local url="$1" destination="$2" expected_hash="${3,,}" expected_size="$4"
    local temporary="$destination.part" actual_hash actual_size reuse=0

    mkdir -p "$(dirname -- "$destination")" ||
        die "$(t drivers_storage_failed "$destination")"

    if [[ -f "$destination" ]]; then
        if [[ -n "$expected_hash" ]]; then
            actual_hash="$(drivers_file_hash "$destination")"
            [[ "$actual_hash" == "$expected_hash" ]] && reuse=1
        elif [[ -n "$expected_size" ]]; then
            actual_size="$(stat -c %s "$destination" 2>/dev/null || printf '0')"
            [[ "$actual_size" == "$expected_size" ]] && reuse=1
        else
            reuse=1
        fi
    fi

    if [[ "$reuse" -eq 1 ]]; then
        info "$(t drivers_driverdex_part_cached "$(basename -- "$destination")")"
        return 0
    fi

    info "$(t drivers_driverdex_part_downloading "$(basename -- "$destination")")"
    if ! drivers_http_fetch "$url" "$destination"; then
        rm -f -- "$temporary"
        return 1
    fi

    if [[ -n "$expected_size" ]]; then
        actual_size="$(stat -c %s "$destination" 2>/dev/null || printf '-1')"
        if [[ "$actual_size" != "$expected_size" ]]; then
            info "$(t drivers_driverdex_part_bad_size "$actual_size" "$expected_size")"
            rm -f -- "$destination"
            return 1
        fi
    fi
    if [[ -n "$expected_hash" ]]; then
        actual_hash="$(drivers_file_hash "$destination")"
        if [[ "$actual_hash" != "$expected_hash" ]]; then
            info "$(t drivers_driverdex_part_bad_hash "$actual_hash")"
            rm -f -- "$destination"
            return 1
        fi
    fi

    info "$(t drivers_driverdex_part_ok "$(basename -- "$destination")")"
    return 0
}

drivers_driverdex_extract() {
    local driver_json="$1" hardware_id="$2" output_dir="$3"
    local driver_id pack base parts_dir extract_dir archive sevenzip
    local part_num filename url expected_hash expected_size destination
    local -a part_files=()

    VED_DRIVERDEX_EXTRACT_DIR=""
    driver_id="$(jq -r '.id // "unknown"' <<<"$driver_json")"
    pack="$(jq -r '.pack // "unknown"' <<<"$driver_json")"
    base="$output_dir/$(drivers_safe_name "$hardware_id")/$(drivers_safe_name "$driver_id")"
    parts_dir="$base/parts"
    extract_dir="$base/extracted"
    mkdir -p "$parts_dir" "$extract_dir" ||
        die "$(t drivers_storage_failed "$base")"

    while IFS=$'\t' read -r part_num filename url expected_hash expected_size; do
        [[ -n "$url" ]] || continue
        [[ -n "$filename" ]] || filename="${url##*/}"
        destination="$parts_dir/$(drivers_safe_name "$filename")"
        drivers_driverdex_download_part "$url" "$destination" \
            "$expected_hash" "$expected_size" || return 1
        part_files+=("$destination")
    done < <(drivers_driverdex_part_fields "$driver_json")
    ((${#part_files[@]} > 0)) || return 1

    archive="$base/$(drivers_safe_name "$driver_id").7z"
    cat -- "${part_files[@]}" >"$archive.part" || return 1
    mv -f "$archive.part" "$archive" || return 1

    sevenzip="$(drivers_sevenzip_bin)" || return 1
    if ! "$sevenzip" x -y -o"$extract_dir" "$archive" >/dev/null 2>&1; then
        info "$(t drivers_driverdex_extract_failed "$pack")"
        return 1
    fi

    VED_DRIVERDEX_EXTRACT_DIR="$extract_dir"
}

drivers_driverdex_write_results() {
    local results="$1" success_file="$2" ids_file="$3" candidates="$4"
    local report="$5" mode="$6" mode_label

    {
        printf 'source: DriverDex\n'
        printf 'report: %s\n' "$report"
        if [[ "$mode" == "search" ]]; then
            printf 'mode: search-only\n'
            printf 'HARDWARE_ID\tSTATUS\tSCORE\tDRIVER_ID\tPACK\tPROVIDER\tVERSION\n'
            awk -F'\t' -v max=5 'BEGIN { OFS="\t" }
                $1 != previous { count=0; previous=$1 }
                count < max {
                    print $1, "SEARCH", $2, $4, $5, $6, $3
                    count++
                }' "$candidates"
            awk -F'\t' -v ok_file="$candidates" '
                FILENAME == ok_file { ok[$1]=1; next }
                !($0 in ok) {
                    print $0, "NO_CANDIDATE", "", "", "", "", ""
                }' OFS='\t' "$candidates" "$ids_file"
        else
            if [[ "$mode" == "download" ]]; then
                mode_label="download-only"
            else
                mode_label="download-and-stage"
            fi
            printf 'mode: %s\n' "$mode_label"
            printf 'HARDWARE_ID\tSTATUS\tSCORE\tDRIVER_ID\tPACK\tPROVIDER\tVERSION\tSTAGED_IN\n'
            awk -F'\t' 'BEGIN { OFS="\t" } { print }' "$success_file"
            awk -F'\t' -v ok_file="$success_file" '
                FILENAME == ok_file { ok[$1]=1; next }
                !($0 in ok) {
                    print $0, "NO_DOWNLOAD", "", "", "", "", "", ""
                }' OFS='\t' "$success_file" "$ids_file"
        fi
    } >"$results" || die "$(t drivers_storage_failed "$results")"
}

drivers_confirm_download() {
    local count="$1" answer

    [[ "$VED_ASSUME_YES" -eq 1 ]] && return 0
    answer="$(ask "$(t drivers_download_prompt "$count")" "n")"
    case "$answer" in
        y|yes|s|si|sí) return 0 ;;
        *) return 1 ;;
    esac
}

drivers_driverdex_run() {
    local report ids_raw ids_file candidates all_file success_file results
    local output mount stage_id first last report_count
    local hwid score version driver_id pack provider json extract_dir stage
    local current="" success=0 count

    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        info "$(t dry_run)"
        print_command curl -fsSL "$DRIVERDEX_INDEX_URL" \
            -o "$(drivers_driverdex_cache_dir)/drivedex_index.json"
        print_command jq -r '.manifest_shards[]?.filename' \
            "$(drivers_driverdex_cache_dir)/drivedex_index.json"
        print_command curl -fsSL "<manifest-url>" \
            -o "$(drivers_driverdex_cache_dir)/<manifest>.json"
        if [[ "$VED_DRIVERDEX_SEARCH_ONLY" -eq 1 ]]; then
            return 0
        fi
        print_command sha256sum "<downloaded-part>"
        print_command 7z x -y -o"<output>/extracted" "<driver-archive>"
        if [[ "$VED_DRIVERDEX_DOWNLOAD_ONLY" -eq 0 ]]; then
            print_command mount -o rw "$VED_DRIVERS_PARTITION" \
                "$VED_RUN_DIR/windows-drivers"
            print_command reged -C -I \
                "$VED_RUN_DIR/windows-drivers/Windows/System32/config/SYSTEM" \
                'HKEY_LOCAL_MACHINE\SOFTWARE' "$VED_RUN_DIR/drivers-runonce.reg"
        fi
        return 0
    fi

    drivers_prepare_storage
    report="${VED_DRIVERDEX_REPORT:-$(drivers_default_report)}"
    info "$(t drivers_driverdex_starting "$report")"

    drivers_require_driverdex_deps
    ids_raw="$VED_RUN_DIR/driverdex-ids.txt"
    ids_file="$VED_RUN_DIR/driverdex-ids-range.txt"
    drivers_driverdex_missing_ids "$report" "$ids_raw"
    report_count="$(wc -l <"$ids_raw")"
    report_count="${report_count//[[:space:]]/}"
    info "$(t drivers_driverdex_report_ids "$report_count")"
    first=$((VED_DRIVERDEX_START + 1))
    if [[ -n "$VED_DRIVERDEX_END" ]]; then
        last="$VED_DRIVERDEX_END"
        sed -n "${first},${last}p" "$ids_raw" >"$ids_file"
    else
        sed -n "${first},\$p" "$ids_raw" >"$ids_file"
    fi
    [[ -s "$ids_file" ]] || die "$(t drivers_driverdex_report_empty "$report")"

    drivers_driverdex_load_shards
    all_file="$VED_DRIVERDEX_ALL_FILE"
    candidates="$VED_RUN_DIR/driverdex-candidates.tsv"
    info "$(t drivers_driverdex_searching "$(wc -l <"$ids_file")")"
    info "$(t drivers_driverdex_indexing)"
    drivers_driverdex_prepare_candidates "$all_file" "$ids_file" "$candidates"
    results="${VED_DRIVERS_STORAGE_DIR:-$(drivers_storage_dir)}/driverdex-results.txt"
    success_file="$VED_RUN_DIR/driverdex-success.tsv"
    : >"$success_file"

    if [[ ! -s "$candidates" ]]; then
        info "$(t drivers_driverdex_no_candidates)"
        if [[ "$VED_DRIVERDEX_SEARCH_ONLY" -eq 1 ]]; then
            drivers_driverdex_write_results "$results" "$success_file" \
                "$ids_file" "$candidates" "$report" "search"
        elif [[ "$VED_DRIVERDEX_DOWNLOAD_ONLY" -eq 1 ]]; then
            drivers_driverdex_write_results "$results" "$success_file" \
                "$ids_file" "$candidates" "$report" "download"
        else
            drivers_driverdex_write_results "$results" "$success_file" \
                "$ids_file" "$candidates" "$report" "stage"
        fi
        return 0
    fi

    count="$(awk -F'\t' '!seen[$1]++ { n++ } END { print n+0 }' "$candidates")"
    info "$(t drivers_driverdex_candidates_found "$count")"

    if [[ "$VED_DRIVERDEX_SEARCH_ONLY" -eq 1 ]]; then
        drivers_driverdex_write_results "$results" "$success_file" "$ids_file" \
            "$candidates" "$report" "search"
        info "$(t drivers_driverdex_results "$results")"
        return 0
    fi

    drivers_confirm_download "$count" || {
        info "$(t drivers_install_cancelled)"
        return 0
    }

    info "$(t drivers_driverdex_downloading)"
    output="$(drivers_driverdex_output_dir)"
    mkdir -p "$output" || die "$(t drivers_storage_failed "$output")"

    if [[ "$VED_DRIVERDEX_DOWNLOAD_ONLY" -eq 0 ]]; then
        drivers_assert_partition
        drivers_mount_partition 1
        mount="$VED_DRIVERS_MOUNT"
        windows_volume_writable "$VED_DRIVERS_PARTITION" "$mount" ||
            die "$(t install_target_readonly "$mount")"
        stage_id="$(drivers_generate_report_id)"
    else
        mount=""
        stage_id=""
    fi

    while IFS=$'\t' read -r hwid score version driver_id pack provider json; do
        [[ -n "$hwid" ]] || continue
        if [[ "$hwid" != "$current" ]]; then
            current="$hwid"
            success=0
        fi
        [[ "$success" -eq 0 ]] || continue

        info "$(t drivers_driverdex_trying "$hwid" "$pack" "$score")"
        drivers_driverdex_extract "$json" "$hwid" "$output" || continue
        extract_dir="$VED_DRIVERDEX_EXTRACT_DIR"

        if [[ "$VED_DRIVERDEX_DOWNLOAD_ONLY" -eq 1 ]]; then
            stage="$extract_dir"
        else
            drivers_stage_directory "$extract_dir" "$mount" "$stage_id" 0 ||
                continue
            stage="$VED_DRIVERS_STAGED_PATH"
        fi

        printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
            "$hwid" "DOWNLOADED" "$score" "$driver_id" "$pack" \
            "$provider" "$version" "$stage" >>"$success_file"
        success=1
        info "$(t drivers_driverdex_success "$hwid" "$pack")"
    done <"$candidates"

    if [[ "$VED_DRIVERDEX_DOWNLOAD_ONLY" -eq 1 ]]; then
        drivers_driverdex_write_results "$results" "$success_file" \
            "$ids_file" "$candidates" "$report" "download"
    else
        drivers_driverdex_write_results "$results" "$success_file" \
            "$ids_file" "$candidates" "$report" "stage"
    fi
    count="$(wc -l <"$success_file")"
    count="${count//[[:space:]]/}"
    info "$(t drivers_driverdex_summary "$count" "$results")"
}

backend_drivers() {
    local action="${VED_DRIVERS_ACTION,,}"

    case "$action" in
        '')
            if [[ -t 0 ]]; then
                select_drivers_action
                action="${VED_DRIVERS_ACTION,,}"
            else
                die "$(t drivers_action_required)"
            fi
            ;;
        audit) action="scan" ;;
    esac

    case "$action" in
        scan) drivers_scan ;;
        install) drivers_install ;;
        list) drivers_list_reports ;;
        download|driverdex) drivers_driverdex_run ;;
        *) die "$(t drivers_action_invalid "$VED_DRIVERS_ACTION")" ;;
    esac
}
