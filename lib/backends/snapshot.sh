# Windows partition snapshot/restore backend.
#
# Two formats are supported:
#   files - tar archive of the mounted NTFS filesystem (overlay restore)
#   raw   - byte-for-byte partition image with dd (full overwrite restore)

: "${VED_SNAPSHOT_ACTION:=}"
: "${VED_SNAPSHOT_MODE:=files}"
: "${VED_SNAPSHOT_MODE_SET:=0}"
: "${VED_SNAPSHOT_NAME:=}"
: "${VED_SNAPSHOT_STORAGE:=}"
: "${VED_SNAPSHOT_PARTITION:=}"
: "${VED_SNAPSHOT_LIST:=0}"
: "${VED_SNAPSHOT_COMPRESS:=1}"
: "${VED_SNAPSHOT_STORAGE_DIR:=}"
: "${VED_SNAPSHOT_MOUNT:=}"
: "${VED_SNAPSHOT_META:=}"
: "${VED_SNAPSHOT_ARCHIVE:=}"
: "${VED_SNAPSHOT_META_MODE:=}"
: "${VED_SNAPSHOT_META_COMPRESSION:=}"

snapshot_storage_dir() {
    local user_home="${HOME:-/root}"

    if [[ -n "${SUDO_USER:-}" && "$SUDO_USER" != "root" ]]; then
        user_home="$(getent passwd "$SUDO_USER" 2>/dev/null | cut -d: -f6 || true)"
        [[ -n "$user_home" ]] || user_home="${HOME:-/root}"
    fi

    printf '%s' "${VED_SNAPSHOT_STORAGE:-$user_home/.local/share/ved/windows/snapshots}"
}

snapshot_prepare_storage() {
    VED_SNAPSHOT_STORAGE_DIR="$(snapshot_storage_dir)"
    mkdir -p "$VED_SNAPSHOT_STORAGE_DIR" ||
        die "$(t snapshot_storage_failed "$VED_SNAPSHOT_STORAGE_DIR")"
}

snapshot_sanitize_name() {
    local name="${1:-snapshot}" clean

    clean="${name//[^A-Za-z0-9._-]/_}"
    clean="${clean#_}"
    clean="${clean%_}"
    printf '%s' "${clean:-snapshot}"
}

snapshot_generate_id() {
    local base name candidate suffix=0
    local -a taken=()

    base="$(date +%Y%m%d-%H%M%S)"
    name="$(snapshot_sanitize_name "${1:-snapshot}")"
    mapfile -t taken < <(find "$VED_SNAPSHOT_STORAGE_DIR" -maxdepth 1 \
        \( -name '*.meta' -o -name '*.tar' -o -name '*.tar.zst' \
           -o -name '*.img' -o -name '*.img.zst' \) -printf '%f\n' 2>/dev/null || true)

    candidate="${base}-${name}"
    while printf '%s\n' "${taken[@]}" | grep -Fxq "$candidate.meta" ||
          printf '%s\n' "${taken[@]}" | grep -Fxq "$candidate.tar" ||
          printf '%s\n' "${taken[@]}" | grep -Fxq "$candidate.tar.zst" ||
          printf '%s\n' "${taken[@]}" | grep -Fxq "$candidate.img" ||
          printf '%s\n' "${taken[@]}" | grep -Fxq "$candidate.img.zst"; do
        suffix=$((suffix + 1))
        candidate="${base}-${suffix}-${name}"
    done

    printf '%s' "$candidate"
}

snapshot_compression_kind() {
    if [[ "$VED_SNAPSHOT_COMPRESS" -eq 1 ]] && have zstd; then
        printf 'zstd'
    else
        printf 'none'
    fi
}

snapshot_meta_path() {
    printf '%s/%s.meta' "$VED_SNAPSHOT_STORAGE_DIR" "$1"
}

snapshot_write_meta() {
    local id="$1" name="$2" mode="$3" partition="$4" archive="$5"
    local compression="$6" size="$7" archive_size="${8:-}" meta

    meta="$(snapshot_meta_path "$id")"
    {
        printf 'id=%s\n' "$id"
        printf 'name=%s\n' "$name"
        printf 'mode=%s\n' "$mode"
        printf 'partition=%s\n' "$partition"
        printf 'archive=%s\n' "$archive"
        printf 'compression=%s\n' "$compression"
        printf 'size=%s\n' "$size"
        [[ -n "$archive_size" ]] && printf 'archive_size=%s\n' "$archive_size"
        printf 'created=%s\n' "$(date -Is)"
    } >"$meta" || die "$(t snapshot_storage_failed "$meta")"
}

snapshot_read_meta() {
    local meta="$1" key="$2"

    grep -m1 "^$key=" "$meta" 2>/dev/null | cut -d= -f2- || true
}

snapshot_meta_files() {
    find "$VED_SNAPSHOT_STORAGE_DIR" -maxdepth 1 -name '*.meta' -type f \
        -printf '%f\n' 2>/dev/null | sort -r || true
}

snapshot_list_snapshots() {
    local -a files=()
    local file meta id name mode size created

    snapshot_prepare_storage
    mapfile -t files < <(snapshot_meta_files)
    if ((${#files[@]} == 0)); then
        info "$(t snapshot_list_empty "$VED_SNAPSHOT_STORAGE_DIR")"
        return 0
    fi

    info "$(t snapshot_list_title "$VED_SNAPSHOT_STORAGE_DIR")"
    info "$(t snapshot_list_header)"
    for file in "${files[@]}"; do
        meta="$VED_SNAPSHOT_STORAGE_DIR/$file"
        id="$(snapshot_read_meta "$meta" id)"
        name="$(snapshot_read_meta "$meta" name)"
        mode="$(snapshot_read_meta "$meta" mode)"
        size="$(snapshot_read_meta "$meta" size)"
        created="$(snapshot_read_meta "$meta" created)"
        printf '  %-30s %-6s %12s %s\n' "$id" "$mode" "$size" "$created"
        if [[ -n "$name" && "$name" != "$id" ]]; then
            printf '      %s\n' "$name"
        fi
    done
    return 0
}

snapshot_find_snapshot() {
    local wanted="$1" file meta id name

    while IFS= read -r file; do
        meta="$VED_SNAPSHOT_STORAGE_DIR/$file"
        id="$(snapshot_read_meta "$meta" id)"
        name="$(snapshot_read_meta "$meta" name)"
        if [[ "$id" == "$wanted" || "$name" == "$wanted" ]]; then
            printf '%s' "$meta"
            return 0
        fi
    done < <(snapshot_meta_files)
    return 1
}

snapshot_resolve_snapshot() {
    local wanted="${1:-$VED_SNAPSHOT_NAME}" meta archive

    [[ -n "$wanted" ]] || die "$(t snapshot_name_required)"
    snapshot_prepare_storage
    meta="$(snapshot_find_snapshot "$wanted")" ||
        die "$(t snapshot_not_found "$wanted")"

    archive="$(snapshot_read_meta "$meta" archive)"
    [[ -n "$archive" && -f "$archive" ]] ||
        die "$(t snapshot_archive_missing "$archive")"

    VED_SNAPSHOT_META="$meta"
    VED_SNAPSHOT_ARCHIVE="$archive"
    VED_SNAPSHOT_META_MODE="$(snapshot_read_meta "$meta" mode)"
    VED_SNAPSHOT_META_COMPRESSION="$(snapshot_read_meta "$meta" compression)"
}

snapshot_assert_partition() {
    [[ -b "$VED_SNAPSHOT_PARTITION" ]] ||
        die "$(t snapshot_partition_invalid "$VED_SNAPSHOT_PARTITION")"
}

snapshot_assert_unmounted() {
    local existing

    existing="$(windows_existing_mountpoint "$VED_SNAPSHOT_PARTITION")"
    [[ -z "$existing" ]] ||
        die "$(t snapshot_partition_mounted "$VED_SNAPSHOT_PARTITION" "$existing")"
}

snapshot_assert_storage_safe() {
    local source

    source="$(findmnt -no SOURCE --target "$VED_SNAPSHOT_STORAGE_DIR" 2>/dev/null || true)"
    [[ -n "$source" ]] || return 0
    [[ "$source" != "$VED_SNAPSHOT_PARTITION" ]] ||
        die "$(t snapshot_storage_conflict "$VED_SNAPSHOT_PARTITION")"
}

snapshot_run() {
    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        info "$(t dry_run)"
        print_command "$@"
        return 0
    fi
    "$@"
}

snapshot_print_pipeline() {
    printf "  "
    print_command "$@"
}

snapshot_partition_size() {
    blockdev --getsize64 "$VED_SNAPSHOT_PARTITION" 2>/dev/null || printf '0'
}

snapshot_human_bytes() {
    local bytes="${1:-0}"

    if command -v numfmt >/dev/null 2>&1; then
        numfmt --to=iec --suffix=B --format='%.1f' "$bytes" 2>/dev/null ||
            printf '%s B' "$bytes"
    else
        printf '%s B' "$bytes"
    fi
}

snapshot_free_space() {
    local path="${1:-$VED_SNAPSHOT_STORAGE_DIR}"

    df -B1 --output=avail "$path" 2>/dev/null |
        tail -n1 | tr -d '[:space:]' || printf '0'
}

# Show an estimate before copying. With compression enabled the required space
# is only an upper bound, so a low-space warning is not turned into an error.
snapshot_check_space() {
    local required="$1" compression="$2" available estimated free

    available="$(snapshot_free_space)"
    [[ "$available" =~ ^[0-9]+$ ]] || return 0

    estimated="$(snapshot_human_bytes "$required")"
    free="$(snapshot_human_bytes "$available")"
    info "$(t snapshot_estimate "$estimated" "$free")"

    if [[ "$compression" == "none" && "$available" -lt "$required" ]]; then
        die "$(t snapshot_space_insufficient "$VED_SNAPSHOT_STORAGE_DIR" \
            "$estimated" "$free")"
    fi
}

snapshot_check_target_space() {
    local target="$1" required="$2" available estimated free

    available="$(snapshot_free_space "$target")"
    [[ "$available" =~ ^[0-9]+$ ]] || return 0

    estimated="$(snapshot_human_bytes "$required")"
    free="$(snapshot_human_bytes "$available")"
    info "$(t snapshot_restore_estimate "$estimated" "$free")"

    if [[ "$required" =~ ^[0-9]+$ && "$available" -lt "$required" ]]; then
        die "$(t snapshot_restore_space_insufficient "$target" \
            "$estimated" "$free")"
    fi
}

# -y must never silently format a Windows partition, so auto-answer "no".
snapshot_confirm_format_target() {
    local answer

    [[ "$VED_ASSUME_YES" -eq 1 ]] && return 1
    answer="$(ask "$(t snapshot_format_target_prompt "$VED_SNAPSHOT_PARTITION")" "n")"
    case "$answer" in
        y|yes|s|si|sí) return 0 ;;
        *) return 1 ;;
    esac
}

snapshot_format_target() {
    info "$(t snapshot_formatting_target "$VED_SNAPSHOT_PARTITION")"
    snapshot_assert_unmounted
    snapshot_run wipefs -a "$VED_SNAPSHOT_PARTITION" ||
        die "$(t snapshot_format_failed "$VED_SNAPSHOT_PARTITION")"
    snapshot_run mkfs.ntfs -f "$VED_SNAPSHOT_PARTITION" ||
        die "$(t snapshot_format_failed "$VED_SNAPSHOT_PARTITION")"
}

snapshot_mount_partition() {
    local writable="$1" target="$VED_RUN_DIR/windows"

    VED_WINDOWS_WRITE="$writable"
    windows_mount_partition "$VED_SNAPSHOT_PARTITION" "$target"
    # windows_mount_partition prints status messages to stdout; keep the path
    # in a global instead of command substitution so tar/dd get a clean value.
    VED_SNAPSHOT_MOUNT="$VED_WINDOWS_MOUNT"
}

snapshot_mount_is_readonly() {
    local mount="$1" options

    options="$(findmnt -no OPTIONS "$mount" 2>/dev/null || true)"
    [[ -n "$options" ]] || return 1
    printf '%s\n' "${options//,/$'\n'}" | grep -qx 'ro'
}

snapshot_confirm_restore() {
    local id="$1" answer

    [[ "$VED_ASSUME_YES" -eq 1 ]] && return 0
    answer="$(ask "$(t snapshot_restore_prompt "$id" "$VED_SNAPSHOT_PARTITION")" "n")"
    case "$answer" in
        y|yes|s|si|sí) return 0 ;;
        *)
            info "$(t snapshot_restore_cancelled)"
            return 1
            ;;
    esac
}

snapshot_files_backup() {
    local id name archive compression source size estimated
    # shellcheck disable=SC2016
    local -a exclude_names=(
        pagefile.sys
        hiberfil.sys
        swapfile.sys
        'System Volume Information'
        '$Recycle.Bin'
    )
    local -a tar_args=(--numeric-owner --one-file-system)
    local -a du_args=()
    local item

    for item in "${exclude_names[@]}"; do
        tar_args+=("--exclude=./$item")
        du_args+=("--exclude=$item")
    done

    snapshot_assert_partition
    snapshot_prepare_storage
    snapshot_assert_storage_safe
    id="$(snapshot_generate_id "$VED_SNAPSHOT_NAME")"
    name="$(snapshot_sanitize_name "${VED_SNAPSHOT_NAME:-$id}")"
    compression="$(snapshot_compression_kind)"
    if [[ "$compression" == "zstd" ]]; then
        archive="$VED_SNAPSHOT_STORAGE_DIR/$id.tar.zst"
        tar_args+=(--zstd)
    else
        archive="$VED_SNAPSHOT_STORAGE_DIR/$id.tar"
    fi

    info "$(t snapshot_creating "$id" "$VED_SNAPSHOT_MODE")"
    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        info "$(t dry_run)"
        snapshot_print_pipeline mount -t auto "$VED_SNAPSHOT_PARTITION" "$VED_RUN_DIR/windows"
        snapshot_print_pipeline tar "${tar_args[@]}" -cf "$archive" \
            -C "$VED_RUN_DIR/windows" .
        return 0
    fi

    snapshot_mount_partition 0
    source="$VED_SNAPSHOT_MOUNT"
    windows_volume_writable "$VED_SNAPSHOT_PARTITION" "$source" ||
        die "$(t windows_hibernated)"

    estimated="$(du -sb "${du_args[@]}" "$source" 2>/dev/null | cut -f1 || printf '0')"
    [[ "$estimated" =~ ^[0-9]+$ ]] || estimated=0
    snapshot_check_space "$estimated" "$compression"

    if ! snapshot_run tar "${tar_args[@]}" -cf "$archive" -C "$source" .; then
        rm -f -- "$archive" || true
        die "$(t snapshot_backup_failed "$archive")"
    fi

    size="$(stat -c %s "$archive" 2>/dev/null || printf '0')"
    snapshot_write_meta "$id" "$name" "files" "$VED_SNAPSHOT_PARTITION" \
        "$archive" "$compression" "$size"
    info "$(t snapshot_created "$id" "$archive")"
}

snapshot_files_restore() {
    local id archive compression target required format_target=0
    local -a tar_args=(--numeric-owner)

    snapshot_assert_partition
    snapshot_resolve_snapshot
    [[ "$VED_SNAPSHOT_META_MODE" == "files" ]] ||
        die "$(t snapshot_mode_mismatch "$VED_SNAPSHOT_ARCHIVE" "files")"
    id="$(snapshot_read_meta "$VED_SNAPSHOT_META" id)"
    archive="$VED_SNAPSHOT_ARCHIVE"
    compression="$VED_SNAPSHOT_META_COMPRESSION"
    required="$(snapshot_read_meta "$VED_SNAPSHOT_META" size)"
    [[ "$required" =~ ^[0-9]+$ ]] || required=0
    [[ "$compression" == "zstd" ]] && tar_args+=(--zstd)

    snapshot_confirm_restore "$id" || return 0
    if [[ "$VED_DRY_RUN" -eq 0 && -t 0 && "$VED_ASSUME_YES" -eq 0 ]] &&
        snapshot_confirm_format_target; then
        format_target=1
    fi

    info "$(t snapshot_restore_starting "$id" "$VED_SNAPSHOT_PARTITION")"
    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        info "$(t dry_run)"
        snapshot_print_pipeline tar "${tar_args[@]}" -xf "$archive" \
            -C "$VED_RUN_DIR/windows"
        return 0
    fi

    if ((format_target)); then
        snapshot_format_target
    fi

    snapshot_mount_partition 1
    target="$VED_SNAPSHOT_MOUNT"
    if snapshot_mount_is_readonly "$target"; then
        die "$(t install_target_readonly "$target")"
    fi
    snapshot_check_target_space "$target" "$required"
    if ! snapshot_run tar "${tar_args[@]}" -xf "$archive" -C "$target"; then
        die "$(t snapshot_restore_failed "$VED_SNAPSHOT_PARTITION")"
    fi
    info "$(t snapshot_restored "$id")"
}

snapshot_raw_backup() {
    local id name archive compression size archive_size

    snapshot_assert_partition
    snapshot_assert_unmounted
    snapshot_prepare_storage
    snapshot_assert_storage_safe
    id="$(snapshot_generate_id "$VED_SNAPSHOT_NAME")"
    name="$(snapshot_sanitize_name "${VED_SNAPSHOT_NAME:-$id}")"
    compression="$(snapshot_compression_kind)"
    if [[ "$compression" == "zstd" ]]; then
        archive="$VED_SNAPSHOT_STORAGE_DIR/$id.img.zst"
    else
        archive="$VED_SNAPSHOT_STORAGE_DIR/$id.img"
    fi
    size="$(snapshot_partition_size)"
    archive_size="$size"
    snapshot_check_space "$size" "$compression"

    info "$(t snapshot_creating "$id" "$VED_SNAPSHOT_MODE")"
    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        info "$(t dry_run)"
        snapshot_print_pipeline dd if="$VED_SNAPSHOT_PARTITION" bs=4M \
            status=progress conv=fsync of="$archive"
        return 0
    fi

    if [[ "$compression" == "zstd" ]]; then
        if ! dd if="$VED_SNAPSHOT_PARTITION" bs=4M status=progress conv=fsync |
            zstd -q -T0 >"$archive"; then
            rm -f -- "$archive" || true
            die "$(t snapshot_backup_failed "$archive")"
        fi
    else
        if ! dd if="$VED_SNAPSHOT_PARTITION" of="$archive" bs=4M \
            status=progress conv=fsync; then
            rm -f -- "$archive" || true
            die "$(t snapshot_backup_failed "$archive")"
        fi
    fi

    archive_size="$(stat -c %s "$archive" 2>/dev/null || printf '%s' "$archive_size")"
    snapshot_write_meta "$id" "$name" "raw" "$VED_SNAPSHOT_PARTITION" \
        "$archive" "$compression" "$size" "$archive_size"
    info "$(t snapshot_created "$id" "$archive")"
}

snapshot_raw_restore() {
    local id archive compression original_size target_size

    snapshot_assert_partition
    snapshot_assert_unmounted
    snapshot_resolve_snapshot
    [[ "$VED_SNAPSHOT_META_MODE" == "raw" ]] ||
        die "$(t snapshot_mode_mismatch "$VED_SNAPSHOT_ARCHIVE" "raw")"
    id="$(snapshot_read_meta "$VED_SNAPSHOT_META" id)"
    archive="$VED_SNAPSHOT_ARCHIVE"
    compression="$VED_SNAPSHOT_META_COMPRESSION"
    original_size="$(snapshot_read_meta "$VED_SNAPSHOT_META" size)"
    target_size="$(snapshot_partition_size)"

    if [[ "$original_size" =~ ^[0-9]+$ && "$target_size" =~ ^[0-9]+$ &&
          "$target_size" -gt 0 && "$original_size" -gt "$target_size" ]]; then
        die "$(t snapshot_target_too_small "$original_size" "$target_size")"
    fi

    snapshot_confirm_restore "$id" || return 0
    info "$(t snapshot_raw_overwrite_notice)"
    info "$(t snapshot_restore_starting "$id" "$VED_SNAPSHOT_PARTITION")"
    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        info "$(t dry_run)"
        snapshot_print_pipeline dd if="$archive" of="$VED_SNAPSHOT_PARTITION" \
            bs=4M status=progress conv=fsync
        return 0
    fi

    if [[ "$compression" == "zstd" ]]; then
        zstd -dc "$archive" |
            dd of="$VED_SNAPSHOT_PARTITION" bs=4M status=progress conv=fsync ||
            die "$(t snapshot_restore_failed "$VED_SNAPSHOT_PARTITION")"
    else
        dd if="$archive" of="$VED_SNAPSHOT_PARTITION" bs=4M \
            status=progress conv=fsync ||
            die "$(t snapshot_restore_failed "$VED_SNAPSHOT_PARTITION")"
    fi
    snapshot_run sync
    info "$(t snapshot_restored "$id")"
}

backend_snapshot() {
    local action="${VED_SNAPSHOT_ACTION,,}" mode="${VED_SNAPSHOT_MODE,,}"

    case "$action" in
        backup|save|create) VED_SNAPSHOT_ACTION="backup" ;;
        restore|load) VED_SNAPSHOT_ACTION="restore" ;;
        list|ls) VED_SNAPSHOT_ACTION="list" ;;
        '')
            if [[ -t 0 ]]; then
                select_snapshot_action
                action="$VED_SNAPSHOT_ACTION"
            else
                die "$(t snapshot_action_required)"
            fi
            ;;
        *) die "$(t snapshot_action_invalid "$VED_SNAPSHOT_ACTION")" ;;
    esac

    if [[ "$VED_SNAPSHOT_ACTION" == "backup" && "$VED_SNAPSHOT_MODE_SET" -eq 0 && -t 0 ]]; then
        select_snapshot_mode
        mode="${VED_SNAPSHOT_MODE,,}"
    fi

    case "$mode" in
        files|file|fs|tar) VED_SNAPSHOT_MODE="files" ;;
        raw|image|block|dd) VED_SNAPSHOT_MODE="raw" ;;
        *) die "$(t snapshot_mode_invalid "$VED_SNAPSHOT_MODE")" ;;
    esac

    if [[ "$VED_SNAPSHOT_LIST" -eq 1 ]]; then
        snapshot_list_snapshots
        return 0
    fi

    if [[ "$VED_SNAPSHOT_ACTION" == "list" ]]; then
        snapshot_list_snapshots
        return 0
    fi

    if [[ -z "$VED_SNAPSHOT_PARTITION" ]]; then
        if [[ -t 0 ]]; then
            [[ -b "$VED_DISK" ]] || select_disk
            select_snapshot_partition
            VED_SNAPSHOT_PARTITION="$VED_INSTALL_PARTITION"
        else
            die "$(t snapshot_partition_required)"
        fi
    fi

    if [[ "$VED_SNAPSHOT_ACTION" == "restore" && -z "$VED_SNAPSHOT_NAME" && -t 0 ]]; then
        select_snapshot_name
        VED_SNAPSHOT_NAME="$(snapshot_read_meta "$VED_SNAPSHOT_META" id)"
    fi

    # Restoring may target a different disk/partition than the one selected
    # during the initial backup-oriented menu.
    if [[ "$VED_SNAPSHOT_ACTION" == "restore" && -t 0 ]]; then
        VED_DISK=""
        select_disk
        select_snapshot_restore_target
    fi

    case "$VED_SNAPSHOT_ACTION" in
        backup)
            if [[ -z "$VED_SNAPSHOT_NAME" && -t 0 ]]; then
                VED_SNAPSHOT_NAME="$(ask "$(t snapshot_name_prompt)" "")"
            fi
            if [[ "$VED_SNAPSHOT_MODE" == "files" ]]; then
                snapshot_files_backup
            else
                snapshot_raw_backup
            fi
            ;;
        restore)
            if [[ "$VED_SNAPSHOT_MODE" == "files" ]]; then
                # The snapshot itself records whether it was a files backup;
                # honour that even when a different --snapshot-mode was given.
                snapshot_resolve_snapshot "$VED_SNAPSHOT_NAME"
                if [[ "$VED_SNAPSHOT_META_MODE" == "raw" ]]; then
                    snapshot_raw_restore
                else
                    snapshot_files_restore
                fi
            else
                snapshot_resolve_snapshot "$VED_SNAPSHOT_NAME"
                if [[ "$VED_SNAPSHOT_META_MODE" == "files" ]]; then
                    snapshot_files_restore
                else
                    snapshot_raw_restore
                fi
            fi
            ;;
    esac
}
