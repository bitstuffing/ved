VED_VERSION="2.1.0"

VED_BACKEND="${VED_BACKEND:-qemu}"
VED_BACKEND_SET="${VED_BACKEND_SET:-0}"
VED_LANG="${VED_LANG:-}"
VED_CONFIG="${VED_CONFIG:-}"
VED_ASSUME_YES="${VED_ASSUME_YES:-0}"
VED_DRY_RUN="${VED_DRY_RUN:-0}"
VED_VERBOSE="${VED_VERBOSE:-0}"
VED_NO_INSTALL="${VED_NO_INSTALL:-0}"
VED_KEEP_TEMP="${VED_KEEP_TEMP:-0}"
VED_SHOW_HELP=0
VED_SHOW_VERSION=0

VED_DISK="${VED_DISK:-}"
VED_IMAGE="${VED_IMAGE:-}"
VED_ROOT_PARTITION="${VED_ROOT_PARTITION:-}"
VED_DOCKER_STORAGE="${VED_DOCKER_STORAGE:-}"
VED_DOCKER_RESET="${VED_DOCKER_RESET:-0}"
VED_DOCKER_LIST="${VED_DOCKER_LIST:-0}"
VED_DOCKER_PRUNE="${VED_DOCKER_PRUNE:-0}"
VED_DOCKER_IMAGE_REF=""
VED_DOCKER_ROOTFS=""
VED_DOCKER_ENV=()
VED_DOCKER_ENTRYPOINT=()
VED_DOCKER_CMD=()
VED_DOCKER_WORKDIR=""
VED_DOCKER_ARCH=""
VED_DOCKER_OS=""
VED_ESP="${VED_ESP:-}"
VED_GUEST_OS="${VED_GUEST_OS:-auto}"
VED_EFI_LOADER="${VED_EFI_LOADER:-}"
VED_EFI_LOADER_SET="${VED_EFI_LOADER_SET:-0}"
VED_STORAGE_MODE="${VED_STORAGE_MODE:-}"
VED_RAM="${VED_RAM:-}"
VED_CPUS="${VED_CPUS:-}"
VED_DISPLAY_MODE="${VED_DISPLAY_MODE:-auto}"
VED_GL="${VED_GL:-auto}"
VED_RENDER_NODE="${VED_RENDER_NODE:-}"
VED_ACCEL="${VED_ACCEL:-auto}"
VED_TPM="${VED_TPM:-auto}"
VED_SECURE_BOOT="${VED_SECURE_BOOT:-0}"
VED_BOOT_MENU="${VED_BOOT_MENU:-1}"
VED_NETWORK="${VED_NETWORK:-user}"
VED_USER="${VED_USER:-}"
VED_COMMAND="${VED_COMMAND:-}"
VED_SHELL="${VED_SHELL:-pwsh}"
VED_SHELL_SET="${VED_SHELL_SET:-0}"
VED_WINDOWS_WRITE="${VED_WINDOWS_WRITE:-0}"
VED_WINDOWS_DRIVE="${VED_WINDOWS_DRIVE:-C}"
VED_WINDOWS_WRITE_SET="${VED_WINDOWS_WRITE_SET:-0}"
VED_WINDOWS_MOUNT=""
VED_WINDOWS_SCRIPT_DIR=""
VED_UPDATE_STAGE_DIR=""
VED_UPDATE_WINDOWS_PATH=""
VED_UPDATE_APPLY_SCRIPT=""
VED_UPDATE_AUTO="${VED_UPDATE_AUTO:-0}"
VED_UPDATE_KB="${VED_UPDATE_KB:-}"
VED_UPDATE_SHOW_STATUS="${VED_UPDATE_SHOW_STATUS:-0}"
VED_UPDATE_VM="${VED_UPDATE_VM:-0}"
VED_UPDATE_MANUAL="${VED_UPDATE_MANUAL:-0}"
VED_UPDATE_BOOT_ENTRY=""
VED_CREATE_WIN_BOOT_ENTRY=0
VED_CREATED_WIN_BOOT_ENTRY=""

# Windows installation from Linux (wimlib backend, no QEMU/KVM)
VED_INSTALL_SOURCE="${VED_INSTALL_SOURCE:-}"
VED_INSTALL_WIM="${VED_INSTALL_WIM:-}"
VED_INSTALL_PARTITION="${VED_INSTALL_PARTITION:-}"
VED_INSTALL_EDITION="${VED_INSTALL_EDITION:-}"
VED_INSTALL_USER="${VED_INSTALL_USER:-}"
VED_INSTALL_STORAGE="${VED_INSTALL_STORAGE:-}"
VED_INSTALL_BCD_SYS="${VED_INSTALL_BCD_SYS:-}"
VED_INSTALL_PASSWORD_FILE="${VED_INSTALL_PASSWORD_FILE:-}"
VED_INSTALL_FORMAT="${VED_INSTALL_FORMAT:-0}"
VED_INSTALL_PREPARE="${VED_INSTALL_PREPARE:-0}"
VED_INSTALL_NO_BCD="${VED_INSTALL_NO_BCD:-0}"
VED_INSTALL_APPLY_MODE="${VED_INSTALL_APPLY_MODE:-auto}"
VED_INSTALL_CACHE=""
VED_INSTALL_ISO_MOUNT=""
VED_INSTALL_TARGET_MOUNT=""
VED_INSTALL_ESP_MOUNT=""
VED_INSTALL_WIM_PATH=""
VED_INSTALL_IMAGE_INDEX=""
VED_INSTALL_IMAGE_NAME=""
VED_INSTALL_APPLY_ACTUAL=""

# Windows partition snapshots (tar files or raw dd images)
VED_SNAPSHOT_ACTION="${VED_SNAPSHOT_ACTION:-}"
VED_SNAPSHOT_MODE="${VED_SNAPSHOT_MODE:-files}"
VED_SNAPSHOT_MODE_SET="${VED_SNAPSHOT_MODE_SET:-0}"
VED_SNAPSHOT_NAME="${VED_SNAPSHOT_NAME:-}"
VED_SNAPSHOT_STORAGE="${VED_SNAPSHOT_STORAGE:-}"
VED_SNAPSHOT_PARTITION="${VED_SNAPSHOT_PARTITION:-}"
VED_SNAPSHOT_LIST="${VED_SNAPSHOT_LIST:-0}"
VED_SNAPSHOT_COMPRESS="${VED_SNAPSHOT_COMPRESS:-1}"

# Windows driver audit and local driver staging
VED_DRIVERS_ACTION="${VED_DRIVERS_ACTION:-}"
VED_DRIVERS_PARTITION="${VED_DRIVERS_PARTITION:-}"
VED_DRIVERS_STORAGE="${VED_DRIVERS_STORAGE:-}"
VED_DRIVERS_DRIVER_DIR="${VED_DRIVERS_DRIVER_DIR:-}"
VED_DRIVERS_LIST="${VED_DRIVERS_LIST:-0}"
VED_DRIVERDEX_REPORT="${VED_DRIVERDEX_REPORT:-}"
VED_DRIVERDEX_CACHE="${VED_DRIVERDEX_CACHE:-}"
VED_DRIVERDEX_OUTPUT="${VED_DRIVERDEX_OUTPUT:-}"
VED_DRIVERDEX_MAX_CANDIDATES="${VED_DRIVERDEX_MAX_CANDIDATES:-10}"
VED_DRIVERDEX_REFRESH="${VED_DRIVERDEX_REFRESH:-0}"
VED_DRIVERDEX_SEARCH_ONLY="${VED_DRIVERDEX_SEARCH_ONLY:-0}"
VED_DRIVERDEX_DOWNLOAD_ONLY="${VED_DRIVERDEX_DOWNLOAD_ONLY:-0}"
VED_DRIVERDEX_START="${VED_DRIVERDEX_START:-0}"
VED_DRIVERDEX_END="${VED_DRIVERDEX_END:-}"

# UEFI boot entry manager (efibootmgr backend)
VED_BOOT_ENTRY="${VED_BOOT_ENTRY:-}"
VED_UEFI_DELETE_WINDOWS="${VED_UEFI_DELETE_WINDOWS:-0}"
VED_UEFI_LIST_ONLY="${VED_UEFI_LIST_ONLY:-0}"

VED_GRAPHICAL="${VED_GRAPHICAL:-0}"
VED_BOOT="${VED_BOOT:-0}"
VED_SESSION="${VED_SESSION:-auto}"
VED_SESSION_SET="${VED_SESSION_SET:-0}"
VED_GUI_TARGET="${VED_GUI_TARGET:-auto}"
VED_GUEST_DISPLAY="${VED_GUEST_DISPLAY:-}"
VED_NESTED_DISPLAY="${VED_NESTED_DISPLAY:-}"
VED_NESTED_PID="${VED_NESTED_PID:-}"
VED_ARCH="${VED_ARCH:-auto}"
VED_YES_ALL=0
VED_VERSION_STRING="$VED_VERSION"

VED_USB_DEVICES=()
VED_BT_RESET=()
VED_USB_AUTO="${VED_USB_AUTO:-auto}"
VED_USB_ADDED=()
VED_USB_SUMMARY=()
if [[ -n "${VED_USB_DEVICES_ENV:-}" ]]; then
    read -r -a VED_USB_DEVICES <<<"$VED_USB_DEVICES_ENV"
elif [[ -n "${VED_USB_DEVICES:-}" ]]; then
    read -r -a VED_USB_DEVICES <<<"$VED_USB_DEVICES"
fi
if [[ -n "${VED_BT_RESET_ENV:-}" ]]; then
    read -r -a VED_BT_RESET <<<"$VED_BT_RESET_ENV"
elif [[ -n "${VED_BT_RESET:-}" ]]; then
    read -r -a VED_BT_RESET <<<"$VED_BT_RESET"
fi

VED_DISTRO_ID=""
VED_DISTRO_NAME=""
VED_DISTRO_LIKE=""
VED_PKG_FAMILY=""
VED_PKG_MGR=""

VED_GUI_USER=""
VED_GUI_UID=""
VED_GUI_GID=""
VED_GUI_HOME=""
VED_GUI_RUNTIME=""
VED_GUI_SESSION_TYPE="${XDG_SESSION_TYPE:-}"
VED_HOST_RUNTIME_DIR=""
VED_GUEST_RUNTIME=""
VED_GUEST_WAYLAND_DISPLAY=""
VED_GUEST_UID=""
VED_GUEST_GID=""
VED_GUEST_SESSION_TYPE=""
VED_GUEST_NO_X11=0
VED_WAYLAND_EXPORT_FAILED=0
VED_GUEST_SESSION_DESKTOP=""
VED_GUEST_CURRENT_DESKTOP=""
VED_GUEST_HOSTNAME=""
VED_GUEST_SYSTEM_BUS_ADDRESS=""
VED_GUEST_SYSTEM_BUS_PID=""
VED_GUEST_LOGIN1_STUB_PID=""
VED_NSPAWN_GUEST_BUS_DIR=""
VED_GUEST_IMAGE_ENV=()
VED_CHROOT_WORKDIR=""
VED_CHROOT_DISABLE_UTS=0
VED_UTS_NAMESPACE_OK=0

VED_OVMF_CODE=""
VED_OVMF_VARS_TEMPLATE=""
VED_OVMF_CODE_FORMAT="raw"
VED_OVMF_VARS_FORMAT="raw"
VED_OVMF_CODE_SECBOOT=""
VED_OVMF_VARS_SECBOOT=""

VED_RUN_DIR=""
VED_RUN_ID=""
VED_VM_DIR=""
VED_SOURCE_MOUNT=""
VED_SOURCE_MOUNT_EXTERNAL=0
VED_COPY_MOUNT=""
VED_CHROOT_DIR=""
VED_GUEST_XAUTHORITY=""
VED_ESP_IMAGE=""
VED_VARS_TEMP=""
VED_QEMU_LOG=""
VED_SPICE_SOCKET=""
VED_QEMU_PID=""
VED_SWTPM_PID=""
VED_RENDER_NODES=()
VED_ACCEL_ACTUAL=""
VED_DISPLAY_ACTUAL=""
VED_IMAGE_FORMAT=""
NSPAWN_ARGS=()
VED_DISPLAY_VIEWER=0
VED_AUDIO_ARGS=()
VED_TPM_ARGS=()
VED_USB_ARGS=()
VED_QEMU_ARGS=()
VED_STORAGE_OPTS=()
VED_EXTRA_BINDS=()

VED_CLEANUP_PIDS=()
VED_CLEANUP_MOUNTS=()
VED_CLEANUP_FILES=()
VED_CLEANUP_DIRS=()
VED_CLEANUP_DONE=0

info() {
    printf '%s\n' "$*"
}

warn() {
    printf '%s %s\n' "$(t warn_prefix)" "$*" >&2
}

die() {
    printf '%s %s\n' "$(t error_prefix)" "$*" >&2
    exit 1
}

debug() {
    if [[ "${VED_VERBOSE:-0}" -eq 1 ]]; then
        printf 'DEBUG: %s\n' "$*" >&2
    fi
}

have() {
    command -v "$1" >/dev/null 2>&1
}

# GNOME Keyring allocates libgcrypt secure memory. In a container/chroot the
# process keeps the host UID, so the system-wide RLIMIT_MEMLOCK can already be
# exhausted by the host session even when this shell still shows several MB.
# Try to raise both limits before entering a graphical session. This only works
# when the caller really has CAP_SYS_RESOURCE; systemd-nspawn additionally sets
# LimitMEMLOCK on its scope unit, which normally has that capability.
raise_graphical_memlock_limit() {
    [[ "${VED_GRAPHICAL:-0}" -eq 1 ]] || return 0

    local soft hard
    soft="$(ulimit -Sl 2>/dev/null || printf '0')"
    hard="$(ulimit -Hl 2>/dev/null || printf '0')"

    [[ "$soft" == "unlimited" ]] && return 0

    if have prlimit; then
        prlimit --memlock=unlimited:unlimited --pid $$ >/dev/null 2>&1 && return 0
        prlimit --memlock=134217728:134217728 --pid $$ >/dev/null 2>&1 && return 0
    fi

    if [[ "$hard" == "unlimited" ]]; then
        ulimit -Sl unlimited >/dev/null 2>&1 && return 0
    elif [[ "$hard" =~ ^[0-9]+$ ]] && ((hard > soft)); then
        ulimit -Sl "$hard" >/dev/null 2>&1 && return 0
    fi

    warn "$(t memlock_raise_failed)"
    return 1
}

# libgcrypt enters FIPS mode if /etc/gcrypt/fips_enabled merely exists. FIPS
# mode forbids its normal unlocked secure-memory fallback, so GNOME Keyring
# aborts with "out of core in secure memory" when mlock cannot be satisfied.
# Mask that force switch for graphical guests; a nested desktop is not a FIPS
# boundary, and the guest's original file is restored when the mount is removed.
prepare_guest_nonfips_config() {
    local root="$1"
    local file="$root/etc/gcrypt/fips_enabled"

    [[ -d "$root/etc" ]] || return 0
    mkdir -p "$(dirname "$file")" 2>/dev/null || return 1
    if [[ -L "$file" ]]; then
        warn "$(t guest_fips_mask_failed)"
        return 1
    fi
    if [[ ! -e "$file" ]]; then
        : >"$file" 2>/dev/null || return 1
    fi
    printf '%s' "$file"
}

require_command() {
    have "$1" || die "$(t missing_command "$1")"
}

quote_arg() {
    local value="$1"

    if [[ -z "$value" ]]; then
        printf "''"
    elif [[ "$value" =~ ^[A-Za-z0-9_./:=,@%+-]*$ ]]; then
        printf '%s' "$value"
    else
        printf '%q' "$value"
    fi
}

# POSIX sh quoting for commands executed inside a guest. Unlike printf %q this
# never emits Bash-only $'...' syntax, so it is safe with chroot's /bin/sh.
shell_quote_posix() {
    local value="$1"
    printf "'%s'" "${value//\'/\'\\\'\'}"
}

print_command() {
    local first=1
    local argument

    for argument in "$@"; do
        if [[ "$first" -eq 0 ]]; then
            printf ' '
        fi
        quote_arg "$argument"
        first=0
    done
}

cleanup_add_mount() {
    VED_CLEANUP_MOUNTS+=("$1")
}

cleanup_add_file() {
    VED_CLEANUP_FILES+=("$1")
}

cleanup_add_dir() {
    VED_CLEANUP_DIRS+=("$1")
}

cleanup_add_pid() {
    VED_CLEANUP_PIDS+=("$1")
}

cleanup_run() {
    local item pid index
    [[ "${VED_CLEANUP_DONE:-0}" -eq 0 ]] || return 0
    VED_CLEANUP_DONE=1
    trap - EXIT INT TERM HUP
    set +e

    printf '\n'
    info "$(t cleanup)"

    for pid in "${VED_CLEANUP_PIDS[@]}"; do
        if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
            kill "$pid" 2>/dev/null
            wait "$pid" 2>/dev/null
        fi
    done

    for ((index = ${#VED_CLEANUP_MOUNTS[@]} - 1; index >= 0; index--)); do
        item="${VED_CLEANUP_MOUNTS[$index]}"
        if mountpoint -q "$item" 2>/dev/null; then
            sync
            umount -R "$item" 2>/dev/null || umount -l "$item" 2>/dev/null
        fi
    done

    if [[ "${VED_KEEP_TEMP:-0}" -eq 1 ]]; then
        info "$(t keeping_temp "$VED_RUN_DIR")"
    else
        for item in "${VED_CLEANUP_FILES[@]}"; do
            [[ -n "$item" && -e "$item" ]] && rm -f -- "$item"
        done

        for ((index = ${#VED_CLEANUP_DIRS[@]} - 1; index >= 0; index--)); do
            item="${VED_CLEANUP_DIRS[$index]}"
            [[ -n "$item" && -d "$item" ]] && rmdir -- "$item" 2>/dev/null
        done
    fi

    info "$(t cleanup_done)"
    return 0
}

sudo_credentials_cached() {
    sudo -n true 2>/dev/null
}

sudo_request_password() {
    local attempts=0
    local max_attempts=3
    local tty_device=""
    local password=""

    if [[ -t 0 ]]; then
        tty_device="/dev/stdin"
    elif ( exec 3<>/dev/tty ) 2>/dev/null; then
        tty_device="/dev/tty"
    fi

    if [[ -z "$tty_device" ]]; then
        return 1
    fi

    while (( attempts < max_attempts )); do
        attempts=$((attempts + 1))
        if ! printf '%s' "$(t sudo_password_prompt)" >"$tty_device" 2>/dev/null; then
            return 1
        fi
        if ! IFS= read -r -s password <"$tty_device" 2>/dev/null; then
            printf '\n' >"$tty_device" 2>/dev/null || true
            return 1
        fi
        printf '\n' >"$tty_device" 2>/dev/null || true

        if printf '%s\n' "$password" | sudo -S -v 2>/dev/null; then
            password=""
            return 0
        fi
        warn "$(t sudo_password_incorrect)"
    done

    password=""
    return 1
}

ensure_root() {
    if [[ "$EUID" -eq 0 ]]; then
        return
    fi

    have sudo || die "$(t root_required)"

    if ! sudo_credentials_cached; then
        sudo_request_password || die "$(t sudo_failed)"
    fi

    info "$(t rerun_sudo)"
    exec sudo \
        --preserve-env=DISPLAY,WAYLAND_DISPLAY,XAUTHORITY,XDG_RUNTIME_DIR,XDG_SESSION_TYPE,DBUS_SESSION_BUS_ADDRESS,VED_LANG,LANG,LC_ALL,LC_MESSAGES,VED_BACKEND,VED_CONFIG,VED_ASSUME_YES,VED_VERBOSE,VED_NO_INSTALL,VED_KEEP_TEMP,VED_SHELL,VED_SHELL_SET,VED_WINDOWS_WRITE,VED_WINDOWS_DRIVE,VED_WINDOWS_WRITE_SET,VED_UPDATE_AUTO,VED_UPDATE_KB,VED_UPDATE_SHOW_STATUS,VED_UPDATE_VM,VED_UPDATE_MANUAL,VED_IMAGE,VED_ESP,VED_DOCKER_STORAGE,VED_DOCKER_RESET,VED_DOCKER_LIST,VED_DOCKER_PRUNE,VED_INSTALL_SOURCE,VED_INSTALL_WIM,VED_INSTALL_PARTITION,VED_INSTALL_EDITION,VED_INSTALL_USER,VED_INSTALL_STORAGE,VED_INSTALL_BCD_SYS,VED_INSTALL_PASSWORD_FILE,VED_INSTALL_FORMAT,VED_INSTALL_PREPARE,VED_INSTALL_NO_BCD,VED_INSTALL_APPLY_MODE,VED_SNAPSHOT_ACTION,VED_SNAPSHOT_MODE,VED_SNAPSHOT_MODE_SET,VED_SNAPSHOT_NAME,VED_SNAPSHOT_STORAGE,VED_SNAPSHOT_PARTITION,VED_SNAPSHOT_LIST,VED_SNAPSHOT_COMPRESS,VED_DRIVERS_ACTION,VED_DRIVERS_PARTITION,VED_DRIVERS_STORAGE,VED_DRIVERS_DRIVER_DIR,VED_DRIVERS_LIST,VED_DRIVERDEX_REPORT,VED_DRIVERDEX_CACHE,VED_DRIVERDEX_OUTPUT,VED_DRIVERDEX_MAX_CANDIDATES,VED_DRIVERDEX_REFRESH,VED_DRIVERDEX_SEARCH_ONLY,VED_DRIVERDEX_DOWNLOAD_ONLY,VED_DRIVERDEX_START,VED_DRIVERDEX_END,VED_BOOT_ENTRY,VED_UEFI_DELETE_WINDOWS,VED_UEFI_LIST_ONLY \
        -- "$VED_MAIN" "$@"
}

detect_graphical_user_identity() {
    if [[ -n "${VED_GUI_USER:-}" && "$VED_GUI_USER" != "root" ]]; then
        :
    elif [[ -n "${SUDO_USER:-}" && "$SUDO_USER" != "root" ]]; then
        VED_GUI_USER="$SUDO_USER"
    else
        VED_GUI_USER="$(logname 2>/dev/null || true)"
        if [[ -z "$VED_GUI_USER" && "$EUID" -ne 0 ]]; then
            VED_GUI_USER="$(id -un)"
        fi
    fi

    if [[ -z "${VED_GUI_USER:-}" || "$VED_GUI_USER" == "root" ]]; then
        return 1
    fi

    VED_GUI_UID="$(id -u "$VED_GUI_USER" 2>/dev/null)" || return 1
    VED_GUI_GID="$(id -g "$VED_GUI_USER" 2>/dev/null)" || return 1
    VED_GUI_HOME="$(getent passwd "$VED_GUI_USER" | cut -d: -f6)"
    VED_GUI_RUNTIME="/run/user/$VED_GUI_UID"
    VED_SPICE_SOCKET="$VED_GUI_RUNTIME/ved-spice-${VED_RUN_ID}.sock"

    return 0
}

detect_graphical_user() {
    detect_graphical_user_identity ||
        die "$(t gui_user_error) $(t execute_from_session)"

    if [[ ! -d "$VED_GUI_RUNTIME" ]]; then
        warn "$(t runtime_missing "$VED_GUI_RUNTIME")"
    fi

    debug "GUI user: $VED_GUI_USER ($VED_GUI_UID:$VED_GUI_GID) home=$VED_GUI_HOME"
}

detect_graphical_user_optional() {
    if detect_graphical_user_identity; then
        if [[ ! -d "$VED_GUI_RUNTIME" ]]; then
            warn "$(t runtime_missing "$VED_GUI_RUNTIME")"
        fi
        debug "GUI user: $VED_GUI_USER ($VED_GUI_UID:$VED_GUI_GID) home=$VED_GUI_HOME"
    else
        VED_GUI_USER=""
        VED_GUI_UID=""
        VED_GUI_GID=""
        VED_GUI_HOME=""
        VED_GUI_RUNTIME=""
        VED_SPICE_SOCKET=""
        VED_HOST_RUNTIME_DIR=""
        VED_GUEST_RUNTIME=""
        VED_GUEST_WAYLAND_DISPLAY=""
        VED_GUEST_UID=""
        VED_GUEST_GID=""
        VED_GUEST_SESSION_TYPE=""
        VED_GUEST_NO_X11=0
        VED_WAYLAND_EXPORT_FAILED=0
        VED_GUEST_SESSION_DESKTOP=""
        VED_GUEST_CURRENT_DESKTOP=""
        VED_GUEST_HOSTNAME=""
        VED_GUEST_SYSTEM_BUS_ADDRESS=""
        VED_GUEST_SYSTEM_BUS_PID=""
        VED_GUEST_LOGIN1_STUB_PID=""
        VED_UTS_NAMESPACE_OK=0
    fi

    return 0
}

gui_env_args() {
    local runtime="${VED_GUI_RUNTIME:-/run/user/$VED_GUI_UID}"
    printf '%s\0' \
        "HOME=$VED_GUI_HOME" \
        "USER=$VED_GUI_USER" \
        "LOGNAME=$VED_GUI_USER" \
        "DISPLAY=${DISPLAY:-:0}" \
        "WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-}" \
        "XDG_RUNTIME_DIR=$runtime" \
        "XDG_SESSION_TYPE=${VED_GUI_SESSION_TYPE:-${XDG_SESSION_TYPE:-wayland}}" \
        "XAUTHORITY=${XAUTHORITY:-$VED_GUI_HOME/.Xauthority}" \
        "DBUS_SESSION_BUS_ADDRESS=${DBUS_SESSION_BUS_ADDRESS:-unix:path=$runtime/bus}" \
        "PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" \
        "SHELL=${SHELL:-/bin/sh}" \
        "TERM=${TERM:-xterm-256color}" \
        "LANG=${LANG:-C.UTF-8}"
}

run_as_gui_user() {
    local -a env_args=()
    while IFS= read -r -d '' item; do
        env_args+=("$item")
    done < <(gui_env_args)
    runuser -u "$VED_GUI_USER" -- env -i "${env_args[@]}" "$@"
}

make_temp_file() {
    local template="$1"
    local file
    file="$(mktemp "$template")"
    cleanup_add_file "$file"
    printf '%s' "$file"
}

make_temp_dir() {
    local template="$1"
    local dir
    dir="$(mktemp -d "$template")"
    cleanup_add_dir "$dir"
    printf '%s' "$dir"
}

initialize_run_directory() {
    local run_base="${VED_RUNTIME_BASE:-/run/ved}"

    mkdir -p "$run_base"
    chmod 700 "$run_base" 2>/dev/null || true
    VED_RUN_DIR="$(mktemp -d "$run_base/run.XXXXXX")" ||
        die "$(t runtime_prepare_failed "$run_base")"
    chmod 700 "$VED_RUN_DIR"
    VED_RUN_ID="${VED_RUN_DIR##*/}"
    cleanup_add_dir "$VED_RUN_DIR"

    VED_VM_DIR="$VED_RUN_DIR/vm"
    VED_SOURCE_MOUNT="$VED_RUN_DIR/efi-source"
    VED_COPY_MOUNT="$VED_RUN_DIR/efi-copy"
    VED_CHROOT_DIR="$VED_RUN_DIR/root"
    VED_QEMU_LOG="$VED_VM_DIR/qemu.log"

    mkdir -p "$VED_VM_DIR"
    cleanup_add_dir "$VED_VM_DIR"
}

valid_efi_loader_path() {
    local loader="$1"
    local component
    local -a components=()

    [[ -z "$loader" ]] && return 0
    [[ "$loader" != /* && "$loader" != *'//' && "$loader" != *$'\n'* ]] || return 1

    IFS=/ read -r -a components <<<"$loader"
    for component in "${components[@]}"; do
        [[ -n "$component" && "$component" != "." && "$component" != ".." ]] || return 1
    done
}

preload_config() {
    local arg config=""
    while (($#)); do
        case "$1" in
            --config)
                config="${2:-}"
                shift
                ;;
            --config=*)
                config="${1#--config=}"
                ;;
        esac
        shift || break
    done
    [[ -n "$config" ]] || config="${VED_CONFIG:-}"
    [[ -n "$config" ]] || return 0
    [[ -r "$config" ]] || die "$(t config_missing "$config")"
    # shellcheck source=/dev/null
    source "$config"
    VED_CONFIG="$config"
}

normalize_boot_entry() {
    local value="${1^^}"

    value="${value#BOOT}"
    [[ "$value" =~ ^[0-9A-F]{4}$ ]] || return 1
    printf 'Boot%s' "$value"
}

parse_cli() {
    local arg
    while (($#)); do
        arg="$1"
        case "$arg" in
            -h|--help)
                VED_SHOW_HELP=1
                ;;
            -V|--version)
                VED_SHOW_VERSION=1
                ;;
            -L|--lang)
                VED_LANG="${2:-}"
                ved_i18n_load
                shift
                ;;
            --lang=*)
                VED_LANG="${arg#--lang=}"
                ved_i18n_load
                ;;
            -b|--backend)
                VED_BACKEND="${2:-}"
                VED_BACKEND_SET=1
                shift
                ;;
            --backend=*)
                VED_BACKEND="${arg#--backend=}"
                VED_BACKEND_SET=1
                ;;
            -d|--disk)
                VED_DISK="${2:-}"
                shift
                ;;
            --disk=*)
                VED_DISK="${arg#--disk=}"
                ;;
            -i|--image)
                VED_IMAGE="${2:-}"
                shift
                ;;
            --image=*)
                VED_IMAGE="${arg#--image=}"
                ;;
            --docker-storage)
                VED_DOCKER_STORAGE="${2:-}"
                shift
                ;;
            --docker-storage=*)
                VED_DOCKER_STORAGE="${arg#--docker-storage=}"
                ;;
            --docker-reset)
                VED_DOCKER_RESET=1
                ;;
            --docker-list)
                VED_DOCKER_LIST=1
                ;;
            --docker-prune)
                VED_DOCKER_PRUNE=1
                ;;
            -p|--root-partition|--partition)
                VED_ROOT_PARTITION="${2:-}"
                shift
                ;;
            --root-partition=*|--partition=*)
                VED_ROOT_PARTITION="${arg#*=}"
                ;;
            --esp)
                VED_ESP="${2:-}"
                shift
                ;;
            --esp=*)
                VED_ESP="${arg#--esp=}"
                ;;
            --os)
                VED_GUEST_OS="${2:-}"
                shift
                ;;
            --os=*)
                VED_GUEST_OS="${arg#--os=}"
                ;;
            --efi-loader)
                VED_EFI_LOADER="${2:-}"
                VED_EFI_LOADER_SET=1
                shift
                ;;
            --efi-loader=*)
                VED_EFI_LOADER="${arg#--efi-loader=}"
                VED_EFI_LOADER_SET=1
                ;;
            --storage)
                VED_STORAGE_MODE="${2:-}"
                shift
                ;;
            --storage=*)
                VED_STORAGE_MODE="${arg#--storage=}"
                ;;
            --ram)
                VED_RAM="${2:-}"
                shift
                ;;
            --ram=*)
                VED_RAM="${arg#--ram=}"
                ;;
            --cpus)
                VED_CPUS="${2:-}"
                shift
                ;;
            --cpus=*)
                VED_CPUS="${arg#--cpus=}"
                ;;
            --display)
                VED_DISPLAY_MODE="${2:-}"
                shift
                ;;
            --display=*)
                VED_DISPLAY_MODE="${arg#--display=}"
                ;;
            --gl)
                VED_GL=1
                ;;
            --no-gl)
                VED_GL=0
                ;;
            --render-node)
                VED_RENDER_NODE="${2:-}"
                shift
                ;;
            --render-node=*)
                VED_RENDER_NODE="${arg#--render-node=}"
                ;;
            --accel)
                VED_ACCEL="${2:-}"
                shift
                ;;
            --accel=*)
                VED_ACCEL="${arg#--accel=}"
                ;;
            --tpm)
                VED_TPM=1
                ;;
            --no-tpm)
                VED_TPM=0
                ;;
            --secure-boot)
                VED_SECURE_BOOT=1
                ;;
            --no-secure-boot)
                VED_SECURE_BOOT=0
                ;;
            --boot-menu)
                VED_BOOT_MENU=1
                ;;
            --no-boot-menu)
                VED_BOOT_MENU=0
                ;;
            --boot-entry|--delete-boot-entry)
                VED_BOOT_ENTRY="${2:-}"
                shift
                ;;
            --boot-entry=*|--delete-boot-entry=*)
                VED_BOOT_ENTRY="${arg#*=}"
                ;;
            --delete-windows-entries|--delete-windows-boot-entries)
                VED_UEFI_DELETE_WINDOWS=1
                ;;
            --uefi-list|--list-boot-entries)
                VED_UEFI_LIST_ONLY=1
                ;;
            --network)
                VED_NETWORK="${2:-}"
                shift
                ;;
            --network=*)
                VED_NETWORK="${arg#--network=}"
                ;;
            --usb)
                VED_USB_DEVICES+=("${2:-}")
                shift
                ;;
            --usb=*)
                VED_USB_DEVICES+=("${arg#--usb=}")
                ;;
            --usb-auto)
                VED_USB_AUTO="${2:-}"
                shift
                ;;
            --usb-auto=*)
                VED_USB_AUTO="${arg#--usb-auto=}"
                ;;
            --no-usb|--no-usb-auto)
                VED_USB_AUTO="none"
                ;;
            --reset-bluetooth|--reset-usb)
                VED_BT_RESET+=("${2:-}")
                shift
                ;;
            --reset-bluetooth=*|--reset-usb=*)
                VED_BT_RESET+=("${arg#*=}")
                ;;
            --user)
                VED_USER="${2:-}"
                shift
                ;;
            --user=*)
                VED_USER="${arg#--user=}"
                ;;
            -c|--command)
                VED_COMMAND="${2:-}"
                shift
                ;;
            --command=*)
                VED_COMMAND="${arg#--command=}"
                ;;
            --shell)
                VED_SHELL="${2:-}"
                VED_SHELL_SET=1
                shift
                ;;
            --shell=*)
                VED_SHELL="${arg#--shell=}"
                VED_SHELL_SET=1
                ;;
            --windows-write)
                VED_WINDOWS_WRITE=1
                ;;
            --windows-ro)
                VED_WINDOWS_WRITE=0
                VED_WINDOWS_WRITE_SET=1
                ;;
            --windows-drive)
                VED_WINDOWS_DRIVE="${2:-}"
                shift
                ;;
            --windows-drive=*)
                VED_WINDOWS_DRIVE="${arg#--windows-drive=}"
                ;;
            --iso|--install-iso)
                VED_INSTALL_SOURCE="${2:-}"
                shift
                ;;
            --iso=*|--install-iso=*)
                VED_INSTALL_SOURCE="${arg#*=}"
                ;;
            --wim|--install-wim)
                VED_INSTALL_WIM="${2:-}"
                shift
                ;;
            --wim=*|--install-wim=*)
                VED_INSTALL_WIM="${arg#*=}"
                ;;
            --target-partition|--install-partition)
                VED_INSTALL_PARTITION="${2:-}"
                shift
                ;;
            --target-partition=*|--install-partition=*)
                VED_INSTALL_PARTITION="${arg#*=}"
                ;;
            --edition|--install-edition)
                VED_INSTALL_EDITION="${2:-}"
                shift
                ;;
            --edition=*|--install-edition=*)
                VED_INSTALL_EDITION="${arg#*=}"
                ;;
            --install-user)
                VED_INSTALL_USER="${2:-}"
                shift
                ;;
            --install-user=*)
                VED_INSTALL_USER="${arg#*=}"
                ;;
            --install-password-file)
                VED_INSTALL_PASSWORD_FILE="${2:-}"
                shift
                ;;
            --install-password-file=*)
                VED_INSTALL_PASSWORD_FILE="${arg#*=}"
                ;;
            --install-storage)
                VED_INSTALL_STORAGE="${2:-}"
                shift
                ;;
            --install-storage=*)
                VED_INSTALL_STORAGE="${arg#*=}"
                ;;
            --bcd-sys)
                VED_INSTALL_BCD_SYS="${2:-}"
                shift
                ;;
            --bcd-sys=*)
                VED_INSTALL_BCD_SYS="${arg#*=}"
                ;;
            --format-target)
                VED_INSTALL_FORMAT=1
                ;;
            --prepare-disk)
                VED_INSTALL_PREPARE=1
                ;;
            --no-bcd)
                VED_INSTALL_NO_BCD=1
                ;;
            --apply-mode)
                VED_INSTALL_APPLY_MODE="${2:-}"
                shift
                ;;
            --apply-mode=*)
                VED_INSTALL_APPLY_MODE="${arg#*=}"
                ;;
            --snapshot-action|--snapshot-mode|--snapshot-name|--snapshot-storage|--snapshot-partition)
                VED_BACKEND="snapshot"
                VED_BACKEND_SET=1
                case "$arg" in
                    --snapshot-action) VED_SNAPSHOT_ACTION="${2:-}" ;;
                    --snapshot-mode) VED_SNAPSHOT_MODE="${2:-}" ; VED_SNAPSHOT_MODE_SET=1 ;;
                    --snapshot-name) VED_SNAPSHOT_NAME="${2:-}" ;;
                    --snapshot-storage) VED_SNAPSHOT_STORAGE="${2:-}" ;;
                    --snapshot-partition) VED_SNAPSHOT_PARTITION="${2:-}" ;;
                esac
                shift
                ;;
            --snapshot-action=*)
                VED_BACKEND="snapshot"
                VED_BACKEND_SET=1
                VED_SNAPSHOT_ACTION="${arg#*=}"
                ;;
            --snapshot-mode=*)
                VED_BACKEND="snapshot"
                VED_BACKEND_SET=1
                VED_SNAPSHOT_MODE="${arg#*=}"
                VED_SNAPSHOT_MODE_SET=1
                ;;
            --snapshot-name=*)
                VED_BACKEND="snapshot"
                VED_BACKEND_SET=1
                VED_SNAPSHOT_NAME="${arg#*=}"
                ;;
            --snapshot-storage=*)
                VED_BACKEND="snapshot"
                VED_BACKEND_SET=1
                VED_SNAPSHOT_STORAGE="${arg#*=}"
                ;;
            --snapshot-partition=*)
                VED_BACKEND="snapshot"
                VED_BACKEND_SET=1
                VED_SNAPSHOT_PARTITION="${arg#*=}"
                ;;
            --list-snapshots|--snapshot-list)
                VED_BACKEND="snapshot"
                VED_BACKEND_SET=1
                VED_SNAPSHOT_LIST=1
                ;;
            --restore)
                VED_BACKEND="snapshot"
                VED_BACKEND_SET=1
                VED_SNAPSHOT_ACTION="restore"
                VED_SNAPSHOT_NAME="${2:-}"
                shift
                ;;
            --restore=*)
                VED_BACKEND="snapshot"
                VED_BACKEND_SET=1
                VED_SNAPSHOT_ACTION="restore"
                VED_SNAPSHOT_NAME="${arg#*=}"
                ;;
            --snapshot-compress)
                VED_SNAPSHOT_COMPRESS=1
                ;;
            --snapshot-no-compress)
                VED_SNAPSHOT_COMPRESS=0
                ;;
            --drivers-action|--drivers-partition|--drivers-storage|--driver-dir|--drivers-dir)
                VED_BACKEND="drivers"
                VED_BACKEND_SET=1
                case "$arg" in
                    --drivers-action) VED_DRIVERS_ACTION="${2:-}" ;;
                    --drivers-partition) VED_DRIVERS_PARTITION="${2:-}" ;;
                    --drivers-storage) VED_DRIVERS_STORAGE="${2:-}" ;;
                    --driver-dir|--drivers-dir) VED_DRIVERS_DRIVER_DIR="${2:-}" ;;
                esac
                shift
                ;;
            --drivers-action=*)
                VED_BACKEND="drivers"
                VED_BACKEND_SET=1
                VED_DRIVERS_ACTION="${arg#*=}"
                ;;
            --drivers-partition=*)
                VED_BACKEND="drivers"
                VED_BACKEND_SET=1
                VED_DRIVERS_PARTITION="${arg#*=}"
                ;;
            --drivers-storage=*)
                VED_BACKEND="drivers"
                VED_BACKEND_SET=1
                VED_DRIVERS_STORAGE="${arg#*=}"
                ;;
            --driver-dir=*|--drivers-dir=*)
                VED_BACKEND="drivers"
                VED_BACKEND_SET=1
                VED_DRIVERS_DRIVER_DIR="${arg#*=}"
                ;;
            --install-drivers)
                VED_BACKEND="drivers"
                VED_BACKEND_SET=1
                VED_DRIVERS_ACTION="install"
                ;;
            --list-driver-reports|--drivers-list)
                VED_BACKEND="drivers"
                VED_BACKEND_SET=1
                VED_DRIVERS_LIST=1
                VED_DRIVERS_ACTION="list"
                ;;
            --driverdex|--download-drivers|--driverdex-download)
                VED_BACKEND="drivers"
                VED_BACKEND_SET=1
                VED_DRIVERS_ACTION="download"
                ;;
            --driverdex-search|--search-drivers)
                VED_BACKEND="drivers"
                VED_BACKEND_SET=1
                VED_DRIVERS_ACTION="download"
                VED_DRIVERDEX_SEARCH_ONLY=1
                ;;
            --driverdex-search-only)
                VED_DRIVERDEX_SEARCH_ONLY=1
                ;;
            --driverdex-refresh)
                VED_DRIVERDEX_REFRESH=1
                ;;
            --driverdex-download-only)
                VED_DRIVERDEX_DOWNLOAD_ONLY=1
                ;;
            --driverdex-report|--driverdex-cache|--driverdex-output|\
            --driverdex-max-candidates|--driverdex-start|--driverdex-end)
                VED_BACKEND="drivers"
                VED_BACKEND_SET=1
                case "$arg" in
                    --driverdex-report) VED_DRIVERDEX_REPORT="${2:-}" ;;
                    --driverdex-cache) VED_DRIVERDEX_CACHE="${2:-}" ;;
                    --driverdex-output) VED_DRIVERDEX_OUTPUT="${2:-}" ;;
                    --driverdex-max-candidates) VED_DRIVERDEX_MAX_CANDIDATES="${2:-}" ;;
                    --driverdex-start) VED_DRIVERDEX_START="${2:-}" ;;
                    --driverdex-end) VED_DRIVERDEX_END="${2:-}" ;;
                esac
                shift
                ;;
            --driverdex-report=*) VED_DRIVERDEX_REPORT="${arg#*=}" ;;
            --driverdex-cache=*) VED_DRIVERDEX_CACHE="${arg#*=}" ;;
            --driverdex-output=*) VED_DRIVERDEX_OUTPUT="${arg#*=}" ;;
            --driverdex-max-candidates=*)
                VED_DRIVERDEX_MAX_CANDIDATES="${arg#*=}"
                ;;
            --driverdex-start=*) VED_DRIVERDEX_START="${arg#*=}" ;;
            --driverdex-end=*) VED_DRIVERDEX_END="${arg#*=}" ;;
            --auto)
                VED_UPDATE_AUTO=1
                ;;
            --auto-vm|--update-vm)
                VED_UPDATE_VM=1
                VED_UPDATE_AUTO=1
                ;;
            --kb)
                VED_UPDATE_KB="${2:-}"
                shift
                ;;
            --kb=*)
                VED_UPDATE_KB="${arg#--kb=}"
                ;;
            --update-status)
                VED_UPDATE_SHOW_STATUS=1
                ;;
            --update-manual)
                VED_UPDATE_MANUAL=1
                [[ "$VED_WINDOWS_WRITE_SET" -eq 1 ]] || VED_WINDOWS_WRITE=1
                ;;
            --graphical)
                VED_GRAPHICAL=1
                ;;
            --boot)
                VED_BOOT=1
                ;;
            --session)
                VED_SESSION="${2:-}"
                VED_SESSION_SET=1
                shift
                ;;
            --session=*)
                VED_SESSION="${arg#--session=}"
                VED_SESSION_SET=1
                ;;
            --app)
                VED_COMMAND="${2:-}"
                VED_SESSION="app"
                VED_SESSION_SET=1
                shift
                ;;
            --app=*)
                VED_COMMAND="${arg#--app=}"
                VED_SESSION="app"
                VED_SESSION_SET=1
                ;;
            --gui|--gui-target|--display-target)
                VED_GUI_TARGET="${2:-}"
                shift
                ;;
            --gui=*|--gui-target=*|--display-target=*)
                VED_GUI_TARGET="${arg#*=}"
                ;;
            --nested)
                VED_GUI_TARGET="nested"
                ;;
            --host-display)
                VED_GUI_TARGET="host"
                ;;
            --arch)
                VED_ARCH="${2:-}"
                shift
                ;;
            --arch=*)
                VED_ARCH="${arg#--arch=}"
                ;;
            --config)
                VED_CONFIG="${2:-}"
                shift
                ;;
            --config=*)
                VED_CONFIG="${arg#--config=}"
                ;;
            -y|--yes)
                VED_ASSUME_YES=1
                ;;
            -n|--dry-run)
                VED_DRY_RUN=1
                ;;
            --no-install)
                VED_NO_INSTALL=1
                ;;
            --keep-temp)
                VED_KEEP_TEMP=1
                ;;
            -v|--verbose)
                VED_VERBOSE=1
                ;;
            --)
                shift
                break
                ;;
            -*)
                die "$(t unknown_option "$arg")"
                ;;
            *)
                die "$(t unexpected_argument "$arg")"
                ;;
        esac
        shift
    done

    case "${VED_BACKEND,,}" in
        qemu|chroot|nspawn|docker|install|install_config|snapshot|drivers|uefi) VED_BACKEND="${VED_BACKEND,,}" ;;
        oci|docker-image) VED_BACKEND="docker" ;;
        powershell|pwsh|windows) VED_BACKEND="powershell" ;;
        install-windows|windows-install|wininstall|wintogo) VED_BACKEND="install" ;;
        install-config|configure-install|config-install|windows-config) VED_BACKEND="install_config" ;;
        snap|windows-snapshot|win-snapshot|backup|restore) VED_BACKEND="snapshot" ;;
        drivers|windows-drivers|win-drivers|driver-audit|driver-scan) VED_BACKEND="drivers" ;;
        driverdex|windows-driverdex|download-drivers)
            VED_BACKEND="drivers"
            [[ -n "$VED_DRIVERS_ACTION" ]] || VED_DRIVERS_ACTION="download"
            ;;
        search-drivers)
            VED_BACKEND="drivers"
            VED_DRIVERS_ACTION="download"
            VED_DRIVERDEX_SEARCH_ONLY=1
            ;;
        efi|efibootmgr|boot-manager|bootmanager) VED_BACKEND="uefi" ;;
        *) die "$(t backend_invalid "$VED_BACKEND")" ;;
    esac

    # -p is the general partition flag; the Windows installation and snapshot
    # backends use it as an alias for their target partition.
    if [[ "$VED_BACKEND" == "install" || "$VED_BACKEND" == "install_config" ||
          "$VED_BACKEND" == "snapshot" || "$VED_BACKEND" == "drivers" ]] &&
       [[ -z "$VED_INSTALL_PARTITION" && -n "$VED_ROOT_PARTITION" ]]; then
        VED_INSTALL_PARTITION="$VED_ROOT_PARTITION"
    fi
    if [[ "$VED_BACKEND" == "snapshot" && -z "$VED_SNAPSHOT_PARTITION" &&
          -n "$VED_INSTALL_PARTITION" ]]; then
        VED_SNAPSHOT_PARTITION="$VED_INSTALL_PARTITION"
    fi
    if [[ "$VED_BACKEND" == "drivers" && -z "$VED_DRIVERS_PARTITION" &&
          -n "$VED_INSTALL_PARTITION" ]]; then
        VED_DRIVERS_PARTITION="$VED_INSTALL_PARTITION"
    fi

    case "${VED_SNAPSHOT_ACTION,,}" in
        ""|backup|save|create|restore|load|list|ls) : ;;
        *) die "$(t snapshot_action_invalid "$VED_SNAPSHOT_ACTION")" ;;
    esac
    case "${VED_SNAPSHOT_MODE,,}" in
        files|file|fs|tar|raw|image|block|dd) : ;;
        *) die "$(t snapshot_mode_invalid "$VED_SNAPSHOT_MODE")" ;;
    esac
    case "${VED_DRIVERS_ACTION,,}" in
        ""|scan|audit|install|list|download|driverdex) : ;;
        *) die "$(t drivers_action_invalid "$VED_DRIVERS_ACTION")" ;;
    esac
    if [[ "${VED_DRIVERS_ACTION,,}" == "install" && -z "$VED_DRIVERS_DRIVER_DIR" && "$VED_DRIVERS_LIST" -eq 0 ]]; then
        die "$(t drivers_dir_required)"
    fi
    if [[ ! "$VED_DRIVERDEX_MAX_CANDIDATES" =~ ^[0-9]+$ ]]; then
        die "$(t drivers_driverdex_number_invalid 'max-candidates' "$VED_DRIVERDEX_MAX_CANDIDATES")"
    fi
    if [[ ! "$VED_DRIVERDEX_START" =~ ^[0-9]+$ ]]; then
        die "$(t drivers_driverdex_number_invalid 'start' "$VED_DRIVERDEX_START")"
    fi
    if [[ -n "$VED_DRIVERDEX_END" && ! "$VED_DRIVERDEX_END" =~ ^[0-9]+$ ]]; then
        die "$(t drivers_driverdex_number_invalid 'end' "$VED_DRIVERDEX_END")"
    fi
    if [[ -n "$VED_DRIVERDEX_END" ]] &&
       ((VED_DRIVERDEX_END > 0 && VED_DRIVERDEX_END <= VED_DRIVERDEX_START)); then
        die "$(t drivers_driverdex_range_invalid "$VED_DRIVERDEX_START" "$VED_DRIVERDEX_END")"
    fi

    # The VM update mode still stages from the Windows partition through the
    # PowerShell backend; only the apply/reboot phase moves into QEMU/KVM.
    if [[ "$VED_UPDATE_VM" -eq 1 ]]; then
        VED_BACKEND="powershell"
        VED_BACKEND_SET=1
    fi

    if [[ "$VED_UPDATE_AUTO" -eq 1 || "$VED_UPDATE_SHOW_STATUS" -eq 1 ||
          -n "$VED_UPDATE_KB" ]] && [[ "$VED_BACKEND" != "powershell" ]]; then
        die "$(t windows_update_powershell_only)"
    fi

    case "${VED_SHELL,,}" in
        pwsh|powershell) VED_SHELL="pwsh" ;;
        cmd) VED_SHELL="cmd" ;;
        update|windows-update|winupdate|wu) VED_SHELL="update" ;;
        *) die "$(t shell_invalid "$VED_SHELL")" ;;
    esac

    # Asking for a specific KB only makes sense in the closed automatic flow.
    if [[ -n "$VED_UPDATE_KB" ]]; then
        VED_UPDATE_AUTO=1
    fi

    if [[ "$VED_UPDATE_AUTO" -eq 1 && "$VED_UPDATE_SHOW_STATUS" -eq 1 ]]; then
        die "$(t windows_update_auto_conflict)"
    fi

    if [[ "$VED_UPDATE_SHOW_STATUS" -eq 1 ]]; then
        VED_SHELL="update"
        VED_SHELL_SET=1
    fi

    if [[ "$VED_UPDATE_MANUAL" -eq 1 ]]; then
        if [[ "$VED_UPDATE_AUTO" -eq 1 || "$VED_UPDATE_VM" -eq 1 ||
              "$VED_UPDATE_SHOW_STATUS" -eq 1 ]]; then
            die "$(t windows_update_manual_conflict)"
        fi
        VED_SHELL="update"
        VED_SHELL_SET=1
        [[ "$VED_WINDOWS_WRITE_SET" -eq 1 ]] || VED_WINDOWS_WRITE=1
    fi

    if [[ "$VED_UPDATE_AUTO" -eq 1 ]]; then
        if [[ "$VED_SHELL_SET" -eq 1 && "$VED_SHELL" != "update" ]]; then
            die "$(t windows_update_auto_shell_conflict)"
        fi
        if [[ "$VED_WINDOWS_WRITE_SET" -eq 1 && "$VED_WINDOWS_WRITE" -eq 0 ]]; then
            die "$(t windows_update_auto_requires_write)"
        fi
        VED_SHELL="update"
        VED_SHELL_SET=1
        VED_WINDOWS_WRITE=1
    fi

    if [[ ! "$VED_WINDOWS_DRIVE" =~ ^[A-Za-z]$ ]]; then
        die "$(t windows_drive_invalid "$VED_WINDOWS_DRIVE")"
    fi
    VED_WINDOWS_DRIVE="${VED_WINDOWS_DRIVE^^}"

    if [[ -n "$VED_INSTALL_SOURCE" && -n "$VED_INSTALL_WIM" ]]; then
        die "$(t install_source_conflict)"
    fi

    case "${VED_INSTALL_APPLY_MODE,,}" in
        auto|volume|directory) VED_INSTALL_APPLY_MODE="${VED_INSTALL_APPLY_MODE,,}" ;;
        *) die "$(t install_apply_mode_invalid "$VED_INSTALL_APPLY_MODE")" ;;
    esac

    if [[ -n "$VED_INSTALL_EDITION" &&
          ( "$VED_INSTALL_EDITION" == */* || "$VED_INSTALL_EDITION" == *\\* ||
            "$VED_INSTALL_EDITION" == *$'\n'* ) ]]; then
        die "$(t install_edition_invalid "$VED_INSTALL_EDITION")"
    fi

    if [[ "$VED_UEFI_LIST_ONLY" -eq 1 &&
          ( -n "$VED_BOOT_ENTRY" || "$VED_UEFI_DELETE_WINDOWS" -eq 1 ) ]]; then
        die "$(t uefi_list_conflict)"
    fi
    if [[ -n "$VED_BOOT_ENTRY" ]]; then
        local -a normalized_entries=() requested_entries=()
        local entry entry_id
        IFS=',' read -r -a requested_entries <<<"$VED_BOOT_ENTRY"
        for entry in "${requested_entries[@]}"; do
            entry="${entry//[[:space:]]/}"
            [[ -n "$entry" ]] || continue
            entry_id="$(normalize_boot_entry "$entry")" ||
                die "$(t uefi_entry_invalid "$entry")"
            normalized_entries+=("$entry_id")
        done
        ((${#normalized_entries[@]} > 0)) ||
            die "$(t uefi_entry_invalid "$VED_BOOT_ENTRY")"
        VED_BOOT_ENTRY="$(IFS=,; printf '%s' "${normalized_entries[*]}")"
    fi

    if [[ -n "$VED_UPDATE_KB" && ! "$VED_UPDATE_KB" =~ ^(KB[0-9]{4,})(,KB[0-9]{4,})*$ ]]; then
        die "$(t windows_update_kb_invalid "$VED_UPDATE_KB")"
    fi

    case "${VED_GUEST_OS,,}" in
        auto|linux|windows) VED_GUEST_OS="${VED_GUEST_OS,,}" ;;
        *) die "$(t guest_os_invalid "$VED_GUEST_OS")" ;;
    esac

    case "${VED_USB_AUTO,,}" in
        auto|all|none) VED_USB_AUTO="${VED_USB_AUTO,,}" ;;
        *) die "$(t usb_auto_invalid "$VED_USB_AUTO")" ;;
    esac

    case "${VED_SESSION,,}" in
        auto|shell|app|desktop|system) VED_SESSION="${VED_SESSION,,}" ;;
        *) die "$(t session_invalid "$VED_SESSION")" ;;
    esac

    case "${VED_GUI_TARGET,,}" in
        auto|host|nested) VED_GUI_TARGET="${VED_GUI_TARGET,,}" ;;
        *) die "$(t gui_target_invalid "$VED_GUI_TARGET")" ;;
    esac

    case "${VED_ARCH,,}" in
        auto|'') VED_ARCH="auto" ;;
        x86_64|amd64) VED_ARCH="x86_64" ;;
        aarch64|arm64) VED_ARCH="aarch64" ;;
        *) die "$(t arch_invalid "$VED_ARCH")" ;;
    esac

    case "${VED_STORAGE_MODE,,}" in
        ''|temp|temporary|snapshot) [[ -z "$VED_STORAGE_MODE" ]] || VED_STORAGE_MODE=temp ;;
        persistent|rw) VED_STORAGE_MODE=persistent ;;
        *) die "$(t storage_invalid "$VED_STORAGE_MODE")" ;;
    esac

    if [[ -n "$VED_RAM" && ! "$VED_RAM" =~ ^[1-9][0-9]*([MmGg])?$ ]]; then
        die "$(t invalid_memory)"
    fi

    if [[ "$VED_EFI_LOADER_SET" -eq 1 ]] && ! valid_efi_loader_path "$VED_EFI_LOADER"; then
        die "$(t invalid_efi_loader "$VED_EFI_LOADER")"
    fi

    case "${VED_DISPLAY_MODE,,}" in
        auto|spice-gl|spice|gtk-gl|gtk|sdl|vnc|none) VED_DISPLAY_MODE="${VED_DISPLAY_MODE,,}" ;;
        *) die "$(t display_invalid "$VED_DISPLAY_MODE")" ;;
    esac

    case "${VED_ACCEL,,}" in
        auto|kvm|tcg) VED_ACCEL="${VED_ACCEL,,}" ;;
        *) die "$(t accel_invalid "$VED_ACCEL")" ;;
    esac

    case "${VED_TPM,,}" in
        auto|0|1|on|off|yes|no|swtpm|passthrough)
            case "${VED_TPM,,}" in
                on|yes) VED_TPM=1 ;;
                off|no) VED_TPM=0 ;;
                *) VED_TPM="${VED_TPM,,}" ;;
            esac
            ;;
        *) die "$(t tpm_invalid "$VED_TPM")" ;;
    esac
}

print_version() {
    printf 'ved %s\n' "$VED_VERSION_STRING"
}

ved_main() {
    local run_args=("$@")

    ved_i18n_load
    preload_config "$@"
    parse_cli "$@"
    ved_i18n_load

    if [[ "$VED_SHOW_HELP" -eq 1 ]]; then
        printf '%s\n' "$(t usage)"
        exit 0
    fi

    if [[ "$VED_SHOW_VERSION" -eq 1 ]]; then
        print_version
        exit 0
    fi

    if [[ "$VED_BACKEND_SET" -eq 0 && -t 0 && -z "$VED_IMAGE" ]]; then
        # Ask for the backend first: Docker/OCI images need no local disk.
        select_backend
        run_args+=(--backend "$VED_BACKEND")

        if [[ "$VED_BACKEND" != "docker" && "$VED_BACKEND" != "install" &&
              "$VED_BACKEND" != "install_config" && "$VED_BACKEND" != "snapshot" &&
              "$VED_BACKEND" != "uefi" &&
              -z "$VED_DISK" && -z "$VED_ROOT_PARTITION" ]]; then
            select_disk
            run_args+=(--disk "$VED_DISK")
        fi
    fi

    if [[ "$VED_BACKEND" == "install" && -t 0 ]]; then
        if [[ -z "$VED_DISK" ]]; then
            select_install_disk
            run_args+=(--disk "$VED_DISK")
        fi
        if [[ "$VED_INSTALL_PREPARE" -eq 0 ]]; then
            if [[ -z "$VED_INSTALL_PARTITION" ]]; then
                select_install_partition
                run_args+=(--target-partition "$VED_INSTALL_PARTITION")
            fi
            if [[ -z "$VED_ESP" ]]; then
                select_install_esp
                run_args+=(--esp "$VED_ESP")
            fi
            if [[ "$VED_INSTALL_FORMAT" -eq 0 ]] &&
                confirm_key install_format_target_prompt 1; then
                VED_INSTALL_FORMAT=1
            fi
        fi
        [[ "$VED_INSTALL_FORMAT" -eq 0 ]] || run_args+=(--format-target)
        if [[ -z "$VED_INSTALL_SOURCE" && -z "$VED_INSTALL_WIM" ]]; then
            select_install_source
            if [[ -n "$VED_INSTALL_SOURCE" ]]; then
                run_args+=(--iso "$VED_INSTALL_SOURCE")
            else
                run_args+=(--wim "$VED_INSTALL_WIM")
            fi
        fi
        [[ "$VED_INSTALL_PREPARE" -eq 0 ]] || run_args+=(--prepare-disk)
    fi

    if [[ "$VED_BACKEND" == "install_config" && -t 0 ]]; then
        if [[ -z "$VED_DISK" && -n "$VED_INSTALL_PARTITION" ]]; then
            VED_DISK="$(install_disk_parent "$VED_INSTALL_PARTITION")"
            run_args+=(--disk "$VED_DISK")
        elif [[ -z "$VED_DISK" ]]; then
            select_disk
            run_args+=(--disk "$VED_DISK")
        fi
        if [[ -z "$VED_INSTALL_PARTITION" ]]; then
            select_install_config_partition
            run_args+=(--target-partition "$VED_INSTALL_PARTITION")
        fi
    fi

    if [[ "$VED_BACKEND" == "snapshot" && -t 0 ]]; then
        if [[ -z "$VED_DISK" && -n "$VED_SNAPSHOT_PARTITION" ]]; then
            VED_DISK="$(install_disk_parent "$VED_SNAPSHOT_PARTITION")"
            run_args+=(--disk "$VED_DISK")
        elif [[ -z "$VED_DISK" ]]; then
            select_disk
            run_args+=(--disk "$VED_DISK")
        fi
        if [[ -z "$VED_SNAPSHOT_PARTITION" ]]; then
            select_snapshot_partition
            VED_SNAPSHOT_PARTITION="$VED_INSTALL_PARTITION"
            run_args+=(--snapshot-partition "$VED_SNAPSHOT_PARTITION")
        fi
    fi

    if [[ "$VED_BACKEND" == "drivers" && -t 0 ]]; then
        if [[ -z "$VED_DRIVERS_ACTION" && "$VED_DRIVERS_LIST" -eq 0 ]]; then
            select_drivers_action
        fi
        if [[ "$VED_DRIVERS_LIST" -eq 0 &&
              "$VED_DRIVERDEX_SEARCH_ONLY" -eq 0 &&
              "$VED_DRIVERDEX_DOWNLOAD_ONLY" -eq 0 ]]; then
            if [[ -z "$VED_DISK" && -n "$VED_DRIVERS_PARTITION" ]]; then
                VED_DISK="$(install_disk_parent "$VED_DRIVERS_PARTITION")"
                run_args+=(--disk "$VED_DISK")
            elif [[ -z "$VED_DISK" ]]; then
                select_disk
                run_args+=(--disk "$VED_DISK")
            fi
            if [[ -z "$VED_DRIVERS_PARTITION" ]]; then
                select_drivers_partition
                run_args+=(--drivers-partition "$VED_DRIVERS_PARTITION")
            fi
        fi
        if [[ -n "$VED_DRIVERS_ACTION" ]]; then
            run_args+=(--drivers-action "$VED_DRIVERS_ACTION")
        fi
        if [[ -n "$VED_DRIVERS_DRIVER_DIR" ]]; then
            run_args+=(--driver-dir "$VED_DRIVERS_DRIVER_DIR")
        fi
        if [[ -n "$VED_DRIVERS_STORAGE" ]]; then
            run_args+=(--drivers-storage "$VED_DRIVERS_STORAGE")
        fi
        if [[ -n "$VED_DRIVERDEX_REPORT" ]]; then
            run_args+=(--driverdex-report "$VED_DRIVERDEX_REPORT")
        fi
        if [[ -n "$VED_DRIVERDEX_CACHE" ]]; then
            run_args+=(--driverdex-cache "$VED_DRIVERDEX_CACHE")
        fi
        if [[ -n "$VED_DRIVERDEX_OUTPUT" ]]; then
            run_args+=(--driverdex-output "$VED_DRIVERDEX_OUTPUT")
        fi
        run_args+=(--driverdex-max-candidates "$VED_DRIVERDEX_MAX_CANDIDATES")
        run_args+=(--driverdex-start "$VED_DRIVERDEX_START")
        [[ -z "$VED_DRIVERDEX_END" ]] ||
            run_args+=(--driverdex-end "$VED_DRIVERDEX_END")
        [[ "$VED_DRIVERDEX_REFRESH" -eq 0 ]] || run_args+=(--driverdex-refresh)
        [[ "$VED_DRIVERDEX_SEARCH_ONLY" -eq 0 ]] ||
            run_args+=(--driverdex-search-only)
        [[ "$VED_DRIVERDEX_DOWNLOAD_ONLY" -eq 0 ]] ||
            run_args+=(--driverdex-download-only)
    fi

    if [[ "$VED_UPDATE_VM" -eq 1 && -z "$VED_DISK" &&
          -z "$VED_ROOT_PARTITION" ]]; then
        if [[ -t 0 ]]; then
            select_disk
            run_args+=(--disk "$VED_DISK")
        else
            die "$(t image_and_disk)"
        fi
    fi

    if [[ "$VED_BACKEND" == "qemu" && -t 0 && "$VED_ARCH" == "auto" ]]; then
        select_arch
        [[ "$VED_ARCH" == "auto" ]] || run_args+=(--arch "$VED_ARCH")
    fi

    if [[ "$VED_BACKEND" != "qemu" && "$VED_BACKEND" != "powershell" &&
          "$VED_BACKEND" != "install" && "$VED_BACKEND" != "install_config" &&
          "$VED_BACKEND" != "snapshot" && "$VED_BACKEND" != "drivers" &&
          "$VED_BACKEND" != "uefi" && -t 0 ]]; then
        select_session
        run_args+=(--session "$VED_SESSION")
        if [[ "$VED_SESSION" == "app" || "$VED_SESSION" == "desktop" ]]; then
            select_gui_target
            run_args+=(--gui "$VED_GUI_TARGET")
        fi
    fi

    if [[ "$VED_BACKEND" == "powershell" && "$VED_SHELL_SET" -eq 0 && -t 0 ]]; then
        select_shell
        run_args+=(--shell "$VED_SHELL")
        if [[ "$VED_UPDATE_MANUAL" -eq 1 ]]; then
            run_args+=(--update-manual --windows-write)
        elif [[ "$VED_UPDATE_VM" -eq 1 ]]; then
            run_args+=(--auto-vm)
        elif [[ "$VED_UPDATE_AUTO" -eq 1 ]]; then
            run_args+=(--auto)
        fi
    fi

    if [[ "$VED_BACKEND" == "qemu" ]]; then
        detect_guest_arch
        [[ "$VED_ARCH" == "auto" ]] || run_args+=(--arch "$VED_ARCH")
    fi

    # Listing snapshots is read-only and works with the invoking user's cache.
    if [[ "$VED_BACKEND" == "snapshot" && "$VED_SNAPSHOT_LIST" -eq 1 ]]; then
        snapshot_list_snapshots
        return 0
    fi

    # Listing driver reports is read-only and uses the invoking user's cache.
    if [[ "$VED_BACKEND" == "drivers" && "$VED_DRIVERS_LIST" -eq 1 ]]; then
        drivers_list_reports
        return 0
    fi

    ensure_root "${run_args[@]}"

    detect_platform
    ensure_dependencies

    trap cleanup_run EXIT INT TERM HUP
    initialize_run_directory

    case "$VED_BACKEND" in
        qemu) backend_qemu ;;
        chroot) backend_chroot ;;
        nspawn) backend_nspawn ;;
        docker) backend_docker ;;
        powershell) backend_powershell ;;
        install) backend_install ;;
        install_config) backend_install_config ;;
        snapshot) backend_snapshot ;;
        drivers) backend_drivers ;;
        uefi) backend_uefi ;;
    esac
}
