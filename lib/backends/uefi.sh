# Manage UEFI boot entries with efibootmgr (inspect and delete stale entries).
VED_UEFI_IDS=()
VED_UEFI_ACTIVE=()
VED_UEFI_DESCRIPTIONS=()
VED_UEFI_PATHS=()
VED_UEFI_IS_WINDOWS=()
VED_UEFI_SELECTED=()

uefi_available() {
    [[ -d /sys/firmware/efi ]] || die "$(t uefi_unavailable)"
}

uefi_raw_entries() {
    local output

    # The verbose form contains the EFI device path, which is the reliable way
    # to recognize Windows even when the label was renamed or localized.
    if output="$(efibootmgr -v 2>/dev/null)"; then
        printf '%s\n' "$output"
        return 0
    fi
    output="$(efibootmgr 2>/dev/null)" || die "$(t uefi_list_failed)"
    printf '%s\n' "$output"
}

uefi_parse_entries() {
    awk '
        /^Boot[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]/ {
            id = toupper(substr($0, 5, 4))
            marker = substr($0, 9, 1)
            active = (marker == "*") ? "*" : "-"
            rest = substr($0, 10)
            gsub(/\r$/, "", rest)

            count = split(rest, fields, "\t")
            description = fields[1]
            path = (count > 1) ? fields[2] : ""

            printf "Boot%s\t%s\t%s\t%s\n", id, active, description, path
        }
    ' <<<"$1"
}

uefi_entry_is_windows() {
    local text="${1,,} ${2,,}"

    [[ "$text" == *windows* || "$text" == *bootmgfw.efi* ||
       "$text" == *efi*microsoft*boot* ]]
}

uefi_load_entries() {
    local output line id active description path

    VED_UEFI_IDS=()
    VED_UEFI_ACTIVE=()
    VED_UEFI_DESCRIPTIONS=()
    VED_UEFI_PATHS=()
    VED_UEFI_IS_WINDOWS=()

    output="$(uefi_raw_entries)" || return 1
    while IFS=$'\t' read -r id active description path; do
        [[ "$id" =~ ^Boot[0-9A-F]{4}$ ]] || continue
        VED_UEFI_IDS+=("$id")
        VED_UEFI_ACTIVE+=("${active:--}")
        VED_UEFI_DESCRIPTIONS+=("$description")
        VED_UEFI_PATHS+=("$path")
        if uefi_entry_is_windows "$description" "$path"; then
            VED_UEFI_IS_WINDOWS+=(1)
        else
            VED_UEFI_IS_WINDOWS+=(0)
        fi
    done < <(uefi_parse_entries "$output")

    ((${#VED_UEFI_IDS[@]} > 0)) || die "$(t uefi_no_entries)"
}

uefi_print_entries() {
    local index tag

    echo
    msg uefi_entries_title
    for index in "${!VED_UEFI_IDS[@]}"; do
        tag=""
        if [[ "${VED_UEFI_IS_WINDOWS[$index]}" -eq 1 ]]; then
            tag=" [$(t uefi_windows_tag)]"
        fi
        printf '  %2d) %s %s  %s%s\n' \
            "$((index + 1))" "${VED_UEFI_ACTIVE[$index]}" \
            "${VED_UEFI_IDS[$index]}" "${VED_UEFI_DESCRIPTIONS[$index]}" "$tag"
        if [[ -n "${VED_UEFI_PATHS[$index]}" ]]; then
            printf '       %s\n' "${VED_UEFI_PATHS[$index]}"
        fi
    done
    echo
    msg uefi_active_legend
}

uefi_index_for_id() {
    local wanted="$1" index

    for index in "${!VED_UEFI_IDS[@]}"; do
        if [[ "${VED_UEFI_IDS[$index]}" == "$wanted" ]]; then
            printf '%s' "$index"
            return 0
        fi
    done
    return 1
}

uefi_add_id() {
    local wanted="$1" index current

    index="$(uefi_index_for_id "$wanted")" || die "$(t uefi_entry_not_found "$wanted")"
    for current in "${VED_UEFI_SELECTED[@]}"; do
        [[ "$current" == "$wanted" ]] && return 0
    done
    VED_UEFI_SELECTED+=("$wanted")
}

uefi_add_all_windows() {
    local index

    for index in "${!VED_UEFI_IDS[@]}"; do
        if [[ "${VED_UEFI_IS_WINDOWS[$index]}" -eq 1 ]]; then
            uefi_add_id "${VED_UEFI_IDS[$index]}"
        fi
    done
}

uefi_requested_entries() {
    local -a tokens=()
    local token entry_id

    VED_UEFI_SELECTED=()
    if [[ -n "$VED_BOOT_ENTRY" ]]; then
        IFS=',' read -r -a tokens <<<"$VED_BOOT_ENTRY"
        for token in "${tokens[@]}"; do
            token="${token//[[:space:]]/}"
            [[ -n "$token" ]] || continue
            entry_id="$(normalize_boot_entry "$token")" ||
                die "$(t uefi_entry_invalid "$token")"
            uefi_add_id "$entry_id"
        done
    fi
    if [[ "$VED_UEFI_DELETE_WINDOWS" -eq 1 ]]; then
        uefi_add_all_windows
    fi
}

uefi_choose_entries() {
    local option answer=""
    local -a tokens=()
    local token entry_id

    echo
    msg uefi_actions_title
    printf '  1) %s\n' "$(t uefi_delete_one)"
    printf '  2) %s\n' "$(t uefi_delete_windows)"
    printf '  0) %s\n' "$(t uefi_cancel)"
    echo

    option="$(ask "$(t uefi_action_prompt)" "0")"
    case "$option" in
        1)
            while [[ -z "$answer" ]]; do
                answer="$(ask "$(t uefi_entry_prompt)" "")"
                case "${answer,,}" in
                    q|quit|exit) return 1 ;;
                esac
            done
            IFS=',' read -r -a tokens <<<"$answer"
            for token in "${tokens[@]}"; do
                token="${token//[[:space:]]/}"
                [[ -n "$token" ]] || continue
                if [[ "$token" =~ ^[0-9]+$ ]]; then
                    ((token >= 1 && token <= ${#VED_UEFI_IDS[@]})) ||
                        die "$(t uefi_entry_not_found "$token")"
                    uefi_add_id "${VED_UEFI_IDS[$((token - 1))]}"
                else
                    entry_id="$(normalize_boot_entry "$token")" ||
                        die "$(t uefi_entry_invalid "$token")"
                    uefi_add_id "$entry_id"
                fi
            done
            ;;
        2) uefi_add_all_windows ;;
        0|q|Q) return 1 ;;
        *) die "$(t invalid_option)" ;;
    esac

    ((${#VED_UEFI_SELECTED[@]} > 0)) || {
        info "$(t uefi_nothing_selected)"
        return 1
    }
}

uefi_delete_selected() {
    local entry entry_list

    ((${#VED_UEFI_SELECTED[@]} > 0)) || {
        info "$(t uefi_nothing_selected)"
        return 0
    }

    entry_list="$(printf '%s, ' "${VED_UEFI_SELECTED[@]}")"
    entry_list="${entry_list%, }"
    msg uefi_delete_summary "$entry_list"
    confirm_key uefi_delete_confirm 0 || {
        info "$(t aborted)"
        return 0
    }

    for entry in "${VED_UEFI_SELECTED[@]}"; do
        info "$(t uefi_deleting "$entry")"
        if [[ "$VED_DRY_RUN" -eq 1 ]]; then
            print_command efibootmgr -b "${entry#Boot}" -B
        else
            efibootmgr -b "${entry#Boot}" -B || die "$(t uefi_delete_failed "$entry")"
        fi
    done
    msg uefi_done
}

backend_uefi() {
    uefi_available
    have efibootmgr || die "$(t uefi_efibootmgr_missing)"

    uefi_load_entries
    uefi_print_entries

    if [[ "$VED_UEFI_LIST_ONLY" -eq 1 ]]; then
        return 0
    fi

    if [[ -z "$VED_BOOT_ENTRY" && "$VED_UEFI_DELETE_WINDOWS" -eq 0 ]]; then
        if [[ ! -t 0 ]]; then
            die "$(t uefi_action_required)"
        fi
        uefi_choose_entries || return 0
    else
        uefi_requested_entries
    fi

    uefi_delete_selected
}
