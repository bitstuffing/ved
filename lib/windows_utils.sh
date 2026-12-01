# Shared Windows helpers used by the PowerShell backend, QEMU and both
# automatic Windows Update modes. Generic disk helpers stay in lib/disks.sh.

# Repeated here so standalone ShellCheck runs see the cross-file state.
: "${VED_ROOT:=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)}"

windows_mount_type() {
    if have ntfs-3g || have mount.ntfs; then
        printf 'ntfs'
    elif grep -qw ntfs3 /proc/filesystems 2>/dev/null; then
        printf 'ntfs3'
    else
        return 1
    fi
}

windows_partition_candidates() {
    local disk="${1:-$VED_DISK}" part fstype label
    while read -r part fstype label; do
        [[ -n "$part" ]] || continue
        case "${fstype,,}" in
            ntfs|ntfs3|bitlocker|*bitlocker*) printf '%s\n' "$part" ;;
            '')
                case "${label,,}" in
                    *windows*|*os*|*system*) printf '%s\n' "$part" ;;
                esac
                ;;
        esac
    done < <(lsblk -nrpo NAME,FSTYPE,LABEL "$disk" 2>/dev/null)
}

detect_windows_partition() {
    local -a candidates=() viable=()
    local part part_info option index mount_type
    local probe_dir="$VED_VM_DIR/windows-probe"

    if [[ -n "$VED_ROOT_PARTITION" ]]; then
        [[ -b "$VED_ROOT_PARTITION" ]] ||
            die "$(t partition_missing "$VED_ROOT_PARTITION")"
        return
    fi

    [[ -n "$VED_DISK" ]] || die "$(t no_disks)"

    mapfile -t candidates < <(windows_partition_candidates)
    ((${#candidates[@]} > 0)) || die "$(t windows_no_partition "$VED_DISK")"

    mount_type="$(windows_mount_type || true)"

    if [[ -n "$mount_type" ]]; then
        mkdir -p "$probe_dir"
        cleanup_add_dir "$probe_dir"
        for part in "${candidates[@]}"; do
            umount_path "$probe_dir"
            if mount -t "$mount_type" -o ro "$part" "$probe_dir" 2>/dev/null; then
                if [[ -d "$probe_dir/Windows/System32" ||
                    -d "$probe_dir/windows/system32" ]]; then
                    viable+=("$part")
                fi
                umount "$probe_dir" 2>/dev/null || true
            fi
        done
    fi

    ((${#viable[@]} > 0)) || viable=("${candidates[@]}")

    if ((${#viable[@]} == 1)); then
        VED_ROOT_PARTITION="${viable[0]}"
        return
    fi

    echo
    info "$(t windows_partitions)"
    echo

    for index in "${!viable[@]}"; do
        part="${viable[$index]}"
        part_info="$(lsblk -dnpo SIZE,FSTYPE,LABEL "$part" 2>/dev/null | tr -s ' ' || true)"
        printf '  %d) %s - %s\n' "$((index + 1))" "$part" "$part_info"
    done

    echo

    while true; do
        option="$(ask "$(t windows_select_partition)" "1")"
        if [[ "$option" =~ ^[0-9]+$ ]] &&
            ((option >= 1 && option <= ${#viable[@]})); then
            VED_ROOT_PARTITION="${viable[$((option - 1))]}"
            break
        fi
        warn "$(t invalid_selection)"
    done

    echo
    info "$(t windows_selected_partition)"
    printf '  %s\n' "$VED_ROOT_PARTITION"
}

windows_existing_mountpoint() {
    local part="$1" mountpoint

    mountpoint="$(lsblk -nrpo MOUNTPOINT "$part" 2>/dev/null | head -n1 || true)"
    [[ -n "$mountpoint" && "$mountpoint" != "[SWAP]" ]] || return 0
    printf '%s' "$mountpoint"
}

# hiberfil.sys is created whenever hibernation is enabled, so it also exists on
# a Windows installation that was shut down cleanly with Fast Startup off. Its
# mere presence is NOT proof that the volume is hibernated. Only a large file
# with a real hibernation header counts when no NTFS probe is available.
windows_is_hibernated() {
    local root="$1" file size magic
    for file in "$root/hiberfil.sys" "$root/Windows/System32/hiberfil.sys"; do
        [[ -f "$file" ]] || continue
        size="$(stat -c %s "$file" 2>/dev/null || printf '0')"
        ((size >= 1048576)) || continue
        # Read the header as hex: command substitution cannot hold NUL bytes,
        # and a zeroed hiberfil.sys is the common clean-shutdown case.
        magic="$(LC_ALL=C od -An -v -tx1 -N4 "$file" 2>/dev/null |
            tr -d ' \n')"
        case "$magic" in
            68696272|48494252|77616b65|57414b45) return 0 ;;
        esac
    done
    return 1
}

# ntfs-3g.probe performs the same safety check as an ntfs-3g read-write mount
# without writing anything. The kernel ntfs3 driver does not do this reliably,
# so prefer the probe whenever ntfs-3g is installed.
windows_volume_writable() {
    local part="$1" root="$2" error
    if command -v ntfs-3g.probe >/dev/null 2>&1; then
        error="$(ntfs-3g.probe --readwrite "$part" 2>&1)" || {
            debug "ntfs-3g.probe refused read-write access: $error"
            return 1
        }
        return 0
    fi
    ! windows_is_hibernated "$root"
}

windows_mount_options() {
    local mode="$1"
    local uid="${VED_GUI_UID:-0}" gid="${VED_GUI_GID:-0}"
    local options="$mode,nosuid,nodev"

    if [[ -n "${VED_GUI_USER:-}" && "$uid" != "0" ]]; then
        options+=",uid=$uid,gid=$gid"
    fi
    printf '%s' "$options"
}

windows_mount_is_readonly() {
    local mount="$1" options

    options="$(findmnt -no OPTIONS "$mount" 2>/dev/null || true)"
    [[ -n "$options" ]] || return 1
    printf '%s\n' "${options//,/$'\n'}" | grep -qx 'ro'
}

windows_mount_partition() {
    local part="$1" target="$2" mount_type fstype options existing mount_error
    local -a mount_command=()

    existing="$(windows_existing_mountpoint "$part")"
    if [[ -n "$existing" ]]; then
        VED_WINDOWS_MOUNT="$existing"
        info "$(t windows_using_existing_mount "$existing")"
        if [[ "$VED_WINDOWS_WRITE" -eq 1 ]]; then
            windows_mount_is_readonly "$existing" &&
                die "$(t windows_readonly_mount "$existing")"
            warn "$(t windows_write_existing_mount)"
        fi
        return 0
    fi

    fstype="$(lsblk -nrpo FSTYPE "$part" 2>/dev/null | head -n1 || true)"
    if [[ "${fstype,,}" == *bitlocker* ]]; then
        die "$(t windows_bitlocker "$part")"
    fi

    mount_type="$(windows_mount_type)" || die "$(t windows_ntfs_missing)"

    info "$(t windows_mounting)"
    mkdir -p "$target"
    umount_path "$target"

    options="$(windows_mount_options ro)"
    mount_command=(mount -t "$mount_type" -o "$options" "$part" "$target")
    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        info "$(t dry_run)"
        print_command "${mount_command[@]}"
        printf '\n'
        VED_WINDOWS_MOUNT="$target"
        return 0
    fi

    if ! mount_error="$("${mount_command[@]}" 2>&1)"; then
        case "$mount_error" in
            *[Bb]it[Ll]ocker*) die "$(t windows_bitlocker "$part")" ;;
            *MFTMirr*|*[Ii]nconsistent*)
                die "$(t windows_ntfs_inconsistent "$part" "$part")" ;;
            *[Hh]ibernat*|*[Ff]ast[Rr]tart*|*[Dd]irty*)
                die "$(t windows_hibernated)" ;;
        esac
        warn "$mount_error"
        debug "mount failed: $mount_error"
        die "$(t windows_mount_failed "$part")"
    fi
    cleanup_add_mount "$target"
    VED_WINDOWS_MOUNT="$target"

    if [[ "$VED_WINDOWS_WRITE" -eq 1 ]]; then
        windows_volume_writable "$part" "$target" ||
            die "$(t windows_hibernated)"
        umount_path "$target"
        options="$(windows_mount_options rw)"
        if mount_error="$(mount -t "$mount_type" -o "$options" "$part" "$target" 2>&1)"; then
            :
        else
            case "$mount_error" in
                *MFTMirr*|*[Ii]nconsistent*)
                    die "$(t windows_ntfs_inconsistent "$part" "$part")" ;;
                *[Hh]ibernat*|*[Ff]ast[Rr]tart*|*[Dd]irty*)
                    die "$(t windows_hibernated)" ;;
                *)
                    warn "$mount_error"
                    debug "read-write mount failed: $mount_error"
                    die "$(t windows_mount_failed "$part")" ;;
            esac
        fi
        cleanup_add_mount "$target"
    fi

    info "$(t windows_ready "$target")"
}

windows_plan_value() {
    local key="$1" file="$2"

    sed -n "s/^${key}=//p" "$file" 2>/dev/null | head -n1 || true
}

# Windows Group Policy INI files are UTF-16LE with a BOM. Reading and editing
# them as plain ASCII silently breaks script registration on a real Windows
# installation, which is why the VM could boot without ever running DISM.
windows_gpo_encoding() {
    local file="$1" magic

    [[ -f "$file" ]] || {
        printf 'none\n'
        return 0
    }
    magic="$(od -An -v -tx1 -N2 "$file" 2>/dev/null | tr -d ' \n')"
    case "$magic" in
        fffe) printf 'utf16le\n' ;;
        feff) printf 'utf16be\n' ;;
        *) printf 'ascii\n' ;;
    esac
}

windows_gpo_decode() {
    local file="$1" encoding

    encoding="$(windows_gpo_encoding "$file")"
    case "$encoding" in
        utf16le)
            command -v iconv >/dev/null 2>&1 || return 1
            tail -c +3 "$file" | iconv -f UTF-16LE -t UTF-8 || return 1
            ;;
        utf16be)
            command -v iconv >/dev/null 2>&1 || return 1
            tail -c +3 "$file" | iconv -f UTF-16BE -t UTF-8 || return 1
            ;;
        *)
            cat "$file" || return 1
            ;;
    esac
}

windows_gpo_encode() {
    local source="$1" target="$2" temporary

    command -v iconv >/dev/null 2>&1 || return 1
    temporary="$target.ved.utf16.tmp"
    {
        printf '\xff\xfe'
        iconv -c -f UTF-8 -t UTF-16LE "$source"
    } >"$temporary" || {
        rm -f "$temporary"
        return 1
    }
    mv -f "$temporary" "$target" || {
        rm -f "$temporary"
        return 1
    }
}

windows_gpo_work_file() {
    local source="$1" work

    work="$(mktemp "${source}.ved.work.XXXXXX")" || return 1
    cleanup_add_file "$work"
    if [[ -f "$source" ]]; then
        windows_gpo_decode "$source" >"$work" || return 1
    else
        : >"$work" || return 1
    fi
    printf '%s\n' "$work"
}

windows_show_update_status() {
    local status=""

    if [[ -f "$VED_WINDOWS_MOUNT/VEDUpdates/ved-update-status.txt" ]]; then
        status="$VED_WINDOWS_MOUNT/VEDUpdates/ved-update-status.txt"
    elif [[ -f "$VED_WINDOWS_MOUNT/VEDUpdates/ved-auto-apply.log" ]]; then
        status="$VED_WINDOWS_MOUNT/VEDUpdates/ved-auto-apply.log"
    fi

    if [[ -z "$status" ]]; then
        warn "$(t windows_update_no_status)"
        return 0
    fi

    info "$(t windows_update_status_title)"
    cat "$status"
    printf '\n'
}

windows_esp_bootloader() {
    local disk="$1" part fstype parttype probe mounted own loader rel
    local -a candidates=()

    while read -r part fstype parttype; do
        [[ -n "$part" ]] || continue
        case "${parttype,,}" in
            c12a7328-f81f-11d2-ba4b-00a0c93ec93b) ;;
            *)
                [[ "${fstype,,}" == vfat || "${fstype,,}" == fat32 ]] || continue
                ;;
        esac
        candidates+=("$part")
    done < <(lsblk -nrpo NAME,FSTYPE,PARTTYPE "$disk" 2>/dev/null)

    for part in "${candidates[@]}"; do
        own=0
        mounted="$(findmnt -nrno TARGET "$part" 2>/dev/null | head -n1 || true)"
        if [[ -n "$mounted" && -d "$mounted" ]]; then
            probe="$mounted"
        else
            probe="$VED_VM_DIR/windows-esp-probe"
            mkdir -p "$probe" 2>/dev/null || continue
            cleanup_add_dir "$probe"
            mount -o ro "$part" "$probe" 2>/dev/null || continue
            own=1
        fi

        for rel in EFI/Microsoft/Boot/bootmgfw.efi \
                   EFI/Microsoft/Boot/bootmgr.efi \
                   EFI/Boot/BootX64.efi; do
            [[ -f "$probe/$rel" ]] || continue
            # BootX64.efi alone is ambiguous: Linux distributors also install a
            # fallback loader there. Accept it only when the same ESP contains
            # Microsoft boot files or the loader itself identifies as Microsoft.
            if [[ "$rel" == EFI/Boot/BootX64.efi &&
                  ! -d "$probe/EFI/Microsoft" ]] &&
                ! grep -aqi microsoft "$probe/$rel" 2>/dev/null; then
                continue
            fi
            printf '%s|\\%s\n' "$part" "${rel//\//\\}"
            if ((own)); then
                umount_path "$probe"
            fi
            return 0
        done
        if ((own)); then
            umount_path "$probe"
        fi
    done
    return 1
}

windows_partition_disk_number() {
    local part="$1" info="" disk="" num=""

    info="$(lsblk -nrpo PKNAME,PARTN "$part" 2>/dev/null | head -n1 || true)"
    read -r disk num <<<"$info"
    if [[ -z "$disk" || ! "$num" =~ ^[0-9]+$ ]]; then
        case "$part" in
            /dev/nvme*p[0-9]*|/dev/mmcblk*p[0-9]*)
                disk="${part%p*}"
                num="${part##*p}"
                ;;
            /dev/sd*[0-9]|/dev/vd*[0-9]|/dev/xvd*[0-9])
                disk="${part%[0-9]*}"
                num="${part##*[!0-9]}"
                ;;
        esac
    fi
    [[ -n "$disk" && "$num" =~ ^[0-9]+$ ]] || return 1
    printf '%s %s\n' "$disk" "$num"
}

windows_remove_startup() {
    local scripts_dir="$VED_WINDOWS_MOUNT/Windows/System32/GroupPolicy/Machine/Scripts"
    local launcher="$scripts_dir/Startup/ved-auto-update.cmd"
    local scripts_ini="$scripts_dir/scripts.ini"
    local scripts_work="" temporary

    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        print_command rm -f "$launcher"
        printf '\n'
        return 0
    fi

    rm -f "$launcher" || true
    [[ -f "$scripts_ini" ]] || return 0

    scripts_work="$(windows_gpo_work_file "$scripts_ini")" || return 0
    temporary="$scripts_work.removed"
    cleanup_add_file "$temporary"

    awk '
        /ved-auto-update\.cmd/ {
            if (match($0, /^[0-9]+/)) {
                drop[substr($0, RSTART, RLENGTH)] = 1
            }
            next
        }
        {
            if (match($0, /^[0-9]+/)) {
                idx = substr($0, RSTART, RLENGTH)
                if ((idx in drop) && /Parameters=/) {
                    next
                }
            }
            print
        }
    ' "$scripts_work" >"$temporary" || return 0
    windows_gpo_encode "$temporary" "$scripts_ini" || return 0
}

windows_write_auto_apply() {
    local kb="$1" candidate="$2" package_names="$3" action="${4:-reboot}"
    local stage="$VED_UPDATE_STAGE_DIR"
    local windows_path="$VED_UPDATE_WINDOWS_PATH"
    local gpt_ini="$VED_WINDOWS_MOUNT/Windows/System32/GroupPolicy/gpt.ini"
    local apply_linux="$stage/ved-auto-apply.ps1"
    local apply_windows="$windows_path\\ved-auto-apply.ps1"
    local scripts_dir="$VED_WINDOWS_MOUNT/Windows/System32/GroupPolicy/Machine/Scripts"
    local startup_dir="$scripts_dir/Startup"
    local launcher="$startup_dir/ved-auto-update.cmd"
    local launcher_windows='C:\Windows\System32\GroupPolicy\Machine\Scripts\Startup\ved-auto-update.cmd'
    local scripts_ini="$scripts_dir/scripts.ini"
    local status_windows="$windows_path\\ved-update-status.txt"
    local scripts_extension='[{42B5FAAE-6536-11D2-AE5A-0000F87571E3}{40B6664F-4972-11D1-A7CA-0000F87571E3}]'
    local stale gpt_version index candidate_index package_name
    local gpt_work="" scripts_work="" temporary="" machine_extensions=""
    local package_list="" first_package=1
    local -a planned_packages=()

    [[ "$action" == reboot || "$action" == shutdown ]] ||
        die "$(t windows_update_plan_invalid)"
    [[ -n "$windows_path" ]] ||
        die "$(t windows_update_gpo_failed)"

    IFS=' ' read -r -a planned_packages <<<"$3"
    for package_name in "${planned_packages[@]}"; do
        [[ -n "$package_name" ]] || continue
        ((first_package)) || package_list+=$'\n'
        package_list+="    '${package_name//\'/\'\'}'"
        first_package=0
    done

    mkdir -p "$startup_dir" ||
        die "$(t windows_update_gpo_failed)"

    # Edit decoded copies first so a failed conversion cannot leave a half-written
    # UTF-16 file behind. Windows only reads the encoded result.
    gpt_work="$(windows_gpo_work_file "$gpt_ini")" ||
        die "$(t windows_update_gpo_failed)"
    if ! grep -q '^\[General\]' "$gpt_work"; then
        temporary="$gpt_work.prefix"
        cleanup_add_file "$temporary"
        printf '[General]\r\n' | cat - "$gpt_work" >"$temporary" ||
            die "$(t windows_update_gpo_failed)"
        mv -f "$temporary" "$gpt_work" ||
            die "$(t windows_update_gpo_failed)"
    fi
    if ! grep -q '^gPCFunctionalityVersion=' "$gpt_work"; then
        printf 'gPCFunctionalityVersion=2\r\n' >>"$gpt_work" ||
            die "$(t windows_update_gpo_failed)"
    fi

    gpt_version="$(sed -n 's/^Version=[[:space:]]*\([0-9][0-9]*\).*/\1/p' \
        "$gpt_work" 2>/dev/null | head -n1 || true)"
    if [[ "$gpt_version" =~ ^[0-9]+$ ]]; then
        gpt_version=$(((gpt_version + 1) & 0xffffffff))
    else
        gpt_version=1
    fi

    temporary="$gpt_work.version"
    cleanup_add_file "$temporary"
    awk -v version="$gpt_version" '
        !done && /^Version=/ {
            print "Version=" version "\r"
            done = 1
            next
        }
        { print }
        END {
            if (!done) print "Version=" version "\r"
        }
    ' "$gpt_work" >"$temporary" ||
        die "$(t windows_update_gpo_failed)"
    mv -f "$temporary" "$gpt_work" ||
        die "$(t windows_update_gpo_failed)"

    # Without the Scripts CSE GUID, Windows does not process scripts.ini at all.
    machine_extensions="$(sed -n 's/^gPCMachineExtensionNames=//p' \
        "$gpt_work" 2>/dev/null | head -n1 || true)"
    machine_extensions="${machine_extensions%$'\r'}"
    if [[ "$machine_extensions" != *"$scripts_extension"* ]]; then
        machine_extensions+="$scripts_extension"
        temporary="$gpt_work.extensions"
        cleanup_add_file "$temporary"
        awk -v extensions="$machine_extensions" '
            /^gPCMachineExtensionNames=/ {
                print "gPCMachineExtensionNames=" extensions "\r"
                done = 1
                next
            }
            { print }
            END {
                if (!done) print "gPCMachineExtensionNames=" extensions "\r"
            }
        ' "$gpt_work" >"$temporary" ||
            die "$(t windows_update_gpo_failed)"
        mv -f "$temporary" "$gpt_work" ||
            die "$(t windows_update_gpo_failed)"
    fi
    windows_gpo_encode "$gpt_work" "$gpt_ini" ||
        die "$(t windows_update_gpo_failed)"

    scripts_work="$(windows_gpo_work_file "$scripts_ini")" ||
        die "$(t windows_update_gpo_failed)"
    while IFS= read -r stale; do
        [[ -n "$stale" ]] || continue
        temporary="$scripts_work.$stale"
        cleanup_add_file "$temporary"
        awk -v idx="$stale" \
            '$0 !~ ("^" idx "CmdLine=") && $0 !~ ("^" idx "Parameters=")' \
            "$scripts_work" >"$temporary" ||
            die "$(t windows_update_gpo_failed)"
        mv -f "$temporary" "$scripts_work" ||
            die "$(t windows_update_gpo_failed)"
    done < <(sed -n 's/^\([0-9][0-9]*\)CmdLine=.*ved-auto-update\.cmd.*/\1/p' \
        "$scripts_work" 2>/dev/null | sort -u)

    index=""
    for candidate_index in {100..999}; do
        if ! grep -q "^${candidate_index}CmdLine=" "$scripts_work"; then
            index="$candidate_index"
            break
        fi
    done
    [[ -n "$index" ]] || die "$(t windows_update_gpo_failed)"

    # The marker is written before PowerShell starts. If it exists but the status
    # file does not, the failure is in the guest script rather than in GPO.
    printf '@echo off\r\n> "%s\\ved-startup-fired.txt" echo VED_STARTUP\r\npowershell.exe -NoProfile -ExecutionPolicy Bypass -File "%s"\r\nexit /b %%errorlevel%%\r\n' \
        "$windows_path" "$apply_windows" >"$launcher" ||
        die "$(t windows_update_gpo_failed)"

    if ! grep -q '^\[Startup\]' "$scripts_work"; then
        printf '\r\n[Startup]\r\n' >>"$scripts_work"
    fi
    printf '%sCmdLine=%s\r\n%sParameters=\r\n' \
        "$index" "$launcher_windows" "$index" >>"$scripts_work" ||
        die "$(t windows_update_gpo_failed)"
    windows_gpo_encode "$scripts_work" "$scripts_ini" ||
        die "$(t windows_update_gpo_failed)"

    cat >"$apply_linux" <<EOF
\$ErrorActionPreference = 'Continue'
\$stage = '$windows_path'
\$status = '$status_windows'
\$log = Join-Path \$stage 'ved-auto-apply.log'
\$kb = '$kb'
\$target = '$candidate'
\$iniIndex = '$index'
\$packageNames = @(
$package_list
)

function Write-VedStatus {
    param([string]\$Text)
    Add-Content -LiteralPath \$status -Value ((Get-Date -Format o) + ' ' + \$Text) -Encoding ASCII
}

function Remove-VedStartupEntry {
    \$startup = Join-Path \$env:SystemRoot 'System32\GroupPolicy\Machine\Scripts\Startup\ved-auto-update.cmd'
    \$scriptsIni = Join-Path \$env:SystemRoot 'System32\GroupPolicy\Machine\Scripts\scripts.ini'
    Remove-Item -LiteralPath \$startup -Force -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath \$scriptsIni) {
        \$pattern = '^' + \$iniIndex + '(CmdLine|Parameters)='
        \$kept = @()
        foreach (\$line in @(Get-Content -LiteralPath \$scriptsIni -ErrorAction SilentlyContinue)) {
            if (\$line -match \$pattern) { continue }
            \$kept += \$line
        }
        Set-Content -LiteralPath \$scriptsIni -Value \$kept -Encoding Unicode
    }
}

Set-Content -LiteralPath \$status -Value ((Get-Date -Format o) + ' START VED automatic Windows Update') -Encoding ASCII
Write-VedStatus ('TARGET ' + \$kb + ' ' + \$target)
try {
    if (\$packageNames.Count -eq 0) {
        throw 'No staged MSU/CAB packages were selected.'
    }
    \$dism = Join-Path \$env:SystemRoot 'System32\dism.exe'
    foreach (\$name in \$packageNames) {
        \$package = Join-Path \$stage \$name
        if (-not (Test-Path -LiteralPath \$package -PathType Leaf)) {
            throw ('Missing staged package: ' + \$name)
        }
        Write-VedStatus ('ADD ' + \$name)
        & \$dism /Online /Add-Package /PackagePath:"\$package" /NoRestart /LogPath:"\$log"
        if (\$LASTEXITCODE -ne 0) {
            throw ('DISM failed for ' + \$name + ' with exit code ' + \$LASTEXITCODE)
        }
    }
    Write-VedStatus ('SUCCESS ' + \$kb + ' ' + \$target)
} catch {
    Write-VedStatus ('FAILED ' + \$_.Exception.Message)
} finally {
    Remove-VedStartupEntry
}
Start-Sleep -Seconds 5
\$shutdown = Join-Path \$env:SystemRoot 'System32\shutdown.exe'
if ('$action' -eq 'shutdown') {
    & \$shutdown /s /t 20 /f /c "VED Windows Update finished in the VM"
} else {
    & \$shutdown /r /t 20 /f /c "VED Windows Update finished; returning to Linux"
}
EOF
}

windows_validate_auto_plan() {
    local kb="$1" candidate="$2" packages="$3"
    local name
    local -a names=()

    [[ "$kb" =~ ^(KB[0-9]{4,})(,KB[0-9]{4,})*$ ]] ||
        die "$(t windows_update_plan_invalid)"
    [[ "$candidate" =~ ^[0-9]+(\.[0-9]+){1,3}$ ]] ||
        die "$(t windows_update_plan_invalid)"

    IFS=' ' read -r -a names <<<"$packages"
    ((${#names[@]} > 0)) || die "$(t windows_update_plan_invalid)"
    for name in "${names[@]}"; do
        [[ "$name" =~ ^[A-Za-z0-9._-]+\.(msu|cab)$ ]] ||
            die "$(t windows_update_plan_invalid)"
    done
}

windows_mount_is_readwrite() {
    local target="$1"

    awk -v target="$target" '
        $2 == target && $4 !~ /(^|,)ro(,|$)/ { found = 1 }
        END { exit !found }
    ' /proc/mounts 2>/dev/null
}

# A Windows guest may safely ignore Linux mounts on the same disk, but it must
# never write to an NTFS volume that the host has already mounted read-write.
assert_windows_disk_usable() {
    local disk="${1:-$VED_DISK}" part mountpoint
    local -a candidates=() mountpoints=()

    if [[ -n "${VED_ROOT_PARTITION:-}" ]]; then
        candidates+=("$VED_ROOT_PARTITION")
    else
        while read -r part _; do
            [[ -n "$part" ]] || continue
            candidates+=("$part")
        done < <(windows_partition_candidates "$disk" 2>/dev/null)
    fi

    for part in "${candidates[@]}"; do
        mountpoints=()
        mapfile -t mountpoints < <(
            lsblk -nrpo MOUNTPOINT "$part" 2>/dev/null |
                grep -Ev '^$|\[SWAP\]' || true
        )
        for mountpoint in "${mountpoints[@]}"; do
            if windows_mount_is_readwrite "$mountpoint"; then
                printf '%s\n' "$mountpoint" >&2
                die "$(t windows_mounted_partition "$part" "$mountpoint")"
            fi
        done
    done
}

# Chosen before the EFI loader is selected, because select_efi_loader() mounts
# the ESP itself and a strict whole-disk check would then reject VED's own mount.
assert_disk_usable_for_vm() {
    local disk="$1"

    if [[ "$VED_GUEST_OS" == "windows" ]] ||
       { [[ "$VED_GUEST_OS" == "auto" ]] &&
         windows_esp_bootloader "$disk" >/dev/null 2>&1; }; then
        assert_windows_disk_usable "$disk"
    else
        assert_unmounted "$disk"
    fi
}
