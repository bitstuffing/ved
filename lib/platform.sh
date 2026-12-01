detect_platform() {
    [[ -r /etc/os-release ]] || die "$(t missing_file /etc/os-release)"

    # shellcheck source=/dev/null
    source /etc/os-release

    VED_DISTRO_ID="${ID:-unknown}"
    VED_DISTRO_NAME="${PRETTY_NAME:-${NAME:-$VED_DISTRO_ID}}"
    VED_DISTRO_LIKE="${ID_LIKE:-}"

    local fingerprint=" ${VED_DISTRO_ID,,} ${VED_DISTRO_LIKE,,} "

    case "$fingerprint" in
        *debian*|*ubuntu*|*linuxmint*|*pop*|*neon*|*kali*|*raspbian*)
            VED_PKG_FAMILY="debian"
            ;;
        *fedora*|*rhel*|*centos*|*nobara*|*rocky*|*almalinux*)
            VED_PKG_FAMILY="fedora"
            ;;
        *arch*|*manjaro*|*endeavouros*|*cachyos*)
            VED_PKG_FAMILY="arch"
            ;;
        *suse*|*sles*)
            VED_PKG_FAMILY="suse"
            ;;
        *alpine*)
            VED_PKG_FAMILY="alpine"
            ;;
        *void*)
            VED_PKG_FAMILY="void"
            ;;
        *)
            VED_PKG_FAMILY="unknown"
            ;;
    esac

    if [[ "$VED_PKG_FAMILY" == "unknown" ]]; then
        if have apt-get; then
            VED_PKG_FAMILY="debian"
        elif have dnf; then
            VED_PKG_FAMILY="fedora"
        elif have pacman; then
            VED_PKG_FAMILY="arch"
        elif have zypper; then
            VED_PKG_FAMILY="suse"
        elif have apk; then
            VED_PKG_FAMILY="alpine"
        elif have xbps-install; then
            VED_PKG_FAMILY="void"
        else
            VED_PKG_FAMILY="unknown"
        fi
    fi

    case "$VED_PKG_FAMILY" in
        debian) VED_PKG_MGR="apt-get" ;;
        fedora) VED_PKG_MGR="dnf" ;;
        arch) VED_PKG_MGR="pacman" ;;
        suse) VED_PKG_MGR="zypper" ;;
        alpine) VED_PKG_MGR="apk" ;;
        void) VED_PKG_MGR="xbps-install" ;;
        *) VED_PKG_MGR="" ;;
    esac

    debug "Distribution: $VED_DISTRO_NAME (family=$VED_PKG_FAMILY, manager=$VED_PKG_MGR)"

    if [[ -z "$VED_PKG_MGR" ]] || ! have "$VED_PKG_MGR"; then
        warn "$(t pkg_manager_unknown)"
    fi
}

package_name() {
    local logical="$1"

    case "$VED_PKG_FAMILY:$logical" in
        debian:qemu) printf '%s' "qemu-system-x86" ;;
        debian:qemu_aarch64) printf '%s' "qemu-system-arm" ;;
        debian:qemu_utils) printf '%s' "qemu-utils" ;;
        debian:qemu_nbd) printf '%s' "qemu-utils" ;;
        debian:ovmf) printf '%s' "ovmf" ;;
        debian:aavmf) printf '%s' "qemu-efi-aarch64" ;;
        debian:virt_viewer) printf '%s' "virt-viewer" ;;
        debian:xephyr) printf '%s' "xserver-xephyr" ;;
        debian:dosfstools) printf '%s' "dosfstools" ;;
        debian:util_linux) printf '%s' "util-linux" ;;
        debian:coreutils) printf '%s' "coreutils" ;;
        debian:findutils) printf '%s' "findutils" ;;
        debian:systemd_container) printf '%s' "systemd-container" ;;
        debian:swtpm) printf '%s' "swtpm" ;;
        debian:ntfs_3g) printf '%s' "ntfs-3g" ;;
        debian:ntfs_format) printf '%s' "ntfs-3g" ;;
        debian:wine) printf '%s' "wine" ;;
        debian:skopeo) printf '%s' "skopeo" ;;
        debian:wimlib) printf '%s' "wimtools" ;;
        debian:gdisk) printf '%s' "gdisk" ;;
        debian:http_client) printf '%s' "curl" ;;
        debian:efibootmgr) printf '%s' "efibootmgr" ;;
        debian:tar) printf '%s' "tar" ;;
        debian:zstd) printf '%s' "zstd" ;;
        debian:iconv) printf '%s' "libc-bin" ;;
        debian:jq) printf '%s' "jq" ;;
        debian:sevenzip) printf '%s' "p7zip-full" ;;
        debian:chntpw) printf '%s' "chntpw" ;;
        debian:reged) printf '%s' "chntpw" ;;
        debian:sampasswd) printf '%s' "chntpw" ;;
        debian:samusrgrp) printf '%s' "chntpw" ;;

        fedora:qemu) printf '%s' "qemu-system-x86" ;;
        fedora:qemu_aarch64) printf '%s' "qemu-system-aarch64" ;;
        fedora:qemu_utils) printf '%s' "qemu-img" ;;
        fedora:qemu_nbd) printf '%s' "qemu-img" ;;
        fedora:ovmf) printf '%s' "edk2-ovmf" ;;
        fedora:aavmf) printf '%s' "edk2-aarch64" ;;
        fedora:virt_viewer) printf '%s' "virt-viewer" ;;
        fedora:xephyr) printf '%s' "xorg-x11-server-Xephyr" ;;
        fedora:dosfstools) printf '%s' "dosfstools" ;;
        fedora:util_linux) printf '%s' "util-linux" ;;
        fedora:coreutils) printf '%s' "coreutils" ;;
        fedora:findutils) printf '%s' "findutils" ;;
        fedora:systemd_container) printf '%s' "systemd-container" ;;
        fedora:swtpm) printf '%s' "swtpm" ;;
        fedora:ntfs_3g) printf '%s' "ntfs-3g" ;;
        fedora:ntfs_format) printf '%s' "ntfs-3g" ;;
        fedora:wine) printf '%s' "wine" ;;
        fedora:skopeo) printf '%s' "skopeo" ;;
        fedora:wimlib) printf '%s' "wimlib-utils" ;;
        fedora:gdisk) printf '%s' "gdisk" ;;
        fedora:http_client) printf '%s' "curl" ;;
        fedora:efibootmgr) printf '%s' "efibootmgr" ;;
        fedora:tar) printf '%s' "tar" ;;
        fedora:zstd) printf '%s' "zstd" ;;
        fedora:iconv) printf '%s' "glibc-common" ;;
        fedora:jq) printf '%s' "jq" ;;
        fedora:sevenzip) printf '%s' "p7zip" ;;
        fedora:chntpw) printf '%s' "chntpw" ;;
        fedora:reged) printf '%s' "chntpw" ;;
        fedora:sampasswd) printf '%s' "chntpw" ;;
        fedora:samusrgrp) printf '%s' "chntpw" ;;

        arch:qemu) printf '%s' "qemu-full" ;;
        arch:qemu_aarch64) printf '%s' "qemu-full" ;;
        arch:qemu_utils) printf '%s' "qemu-full" ;;
        arch:qemu_nbd) printf '%s' "qemu-full" ;;
        arch:ovmf) printf '%s' "ovmf" ;;
        arch:aavmf) printf '%s' "edk2-armvirt" ;;
        arch:virt_viewer) printf '%s' "virt-viewer" ;;
        arch:xephyr) printf '%s' "xorg-server-xephyr" ;;
        arch:dosfstools) printf '%s' "dosfstools" ;;
        arch:util_linux) printf '%s' "util-linux" ;;
        arch:coreutils) printf '%s' "coreutils" ;;
        arch:findutils) printf '%s' "findutils" ;;
        arch:systemd_container) printf '%s' "systemd" ;;
        arch:swtpm) printf '%s' "swtpm" ;;
        arch:ntfs_3g) printf '%s' "ntfs-3g" ;;
        arch:ntfs_format) printf '%s' "ntfs-3g" ;;
        arch:wine) printf '%s' "wine" ;;
        arch:skopeo) printf '%s' "skopeo" ;;
        arch:wimlib) printf '%s' "wimlib" ;;
        arch:gdisk) printf '%s' "gptfdisk" ;;
        arch:http_client) printf '%s' "curl" ;;
        arch:efibootmgr) printf '%s' "efibootmgr" ;;
        arch:tar) printf '%s' "tar" ;;
        arch:zstd) printf '%s' "zstd" ;;
        arch:iconv) printf '%s' "glibc" ;;
        arch:jq) printf '%s' "jq" ;;
        arch:sevenzip) printf '%s' "p7zip" ;;
        arch:chntpw) printf '%s' "chntpw" ;;
        arch:reged) printf '%s' "chntpw" ;;
        arch:sampasswd) printf '%s' "chntpw" ;;
        arch:samusrgrp) printf '%s' "chntpw" ;;

        suse:qemu) printf '%s' "qemu-x86" ;;
        suse:qemu_aarch64) printf '%s' "qemu-arm" ;;
        suse:qemu_utils) printf '%s' "qemu-tools" ;;
        suse:qemu_nbd) printf '%s' "qemu-tools" ;;
        suse:ovmf) printf '%s' "ovmf" ;;
        suse:aavmf) printf '%s' "qemu-uefi-aarch64" ;;
        suse:virt_viewer) printf '%s' "virt-viewer" ;;
        suse:xephyr) printf '%s' "xorg-x11-server-extra" ;;
        suse:dosfstools) printf '%s' "dosfstools" ;;
        suse:util_linux) printf '%s' "util-linux" ;;
        suse:coreutils) printf '%s' "coreutils" ;;
        suse:findutils) printf '%s' "findutils" ;;
        suse:systemd_container) printf '%s' "systemd-container" ;;
        suse:swtpm) printf '%s' "swtpm" ;;
        suse:ntfs_3g) printf '%s' "ntfs-3g" ;;
        suse:ntfs_format) printf '%s' "ntfs-3g" ;;
        suse:wine) printf '%s' "wine" ;;
        suse:skopeo) printf '%s' "skopeo" ;;
        suse:wimlib) printf '%s' "wimlib" ;;
        suse:gdisk) printf '%s' "gptfdisk" ;;
        suse:http_client) printf '%s' "curl" ;;
        suse:efibootmgr) printf '%s' "efibootmgr" ;;
        suse:tar) printf '%s' "tar" ;;
        suse:zstd) printf '%s' "zstd" ;;
        suse:iconv) printf '%s' "glibc" ;;
        suse:jq) printf '%s' "jq" ;;
        suse:sevenzip) printf '%s' "p7zip" ;;
        suse:chntpw) printf '%s' "chntpw" ;;
        suse:reged) printf '%s' "chntpw" ;;
        suse:sampasswd) printf '%s' "chntpw" ;;
        suse:samusrgrp) printf '%s' "chntpw" ;;

        alpine:qemu) printf '%s' "qemu-system-x86_64" ;;
        alpine:qemu_aarch64) printf '%s' "qemu-system-aarch64" ;;
        alpine:qemu_utils) printf '%s' "qemu-img" ;;
        alpine:qemu_nbd) printf '%s' "qemu-img" ;;
        alpine:ovmf) printf '%s' "ovmf" ;;
        alpine:aavmf) printf '%s' "qemu-efi-aarch64" ;;
        alpine:virt_viewer) printf '%s' "virt-viewer" ;;
        alpine:xephyr) printf '%s' "" ;;
        alpine:dosfstools) printf '%s' "dosfstools" ;;
        alpine:util_linux) printf '%s' "util-linux" ;;
        alpine:coreutils) printf '%s' "coreutils" ;;
        alpine:findutils) printf '%s' "findutils" ;;
        alpine:systemd_container) printf '%s' "" ;;
        alpine:swtpm) printf '%s' "swtpm" ;;
        alpine:ntfs_3g) printf '%s' "ntfs-3g" ;;
        alpine:ntfs_format) printf '%s' "ntfs-3g" ;;
        alpine:wine) printf '%s' "wine" ;;
        alpine:skopeo) printf '%s' "skopeo" ;;
        alpine:wimlib) printf '%s' "wimlib" ;;
        alpine:gdisk) printf '%s' "gptfdisk" ;;
        alpine:http_client) printf '%s' "curl" ;;
        alpine:efibootmgr) printf '%s' "efibootmgr" ;;
        alpine:tar) printf '%s' "tar" ;;
        alpine:zstd) printf '%s' "zstd" ;;
        alpine:iconv) printf '%s' "musl-utils" ;;
        alpine:jq) printf '%s' "jq" ;;
        alpine:sevenzip) printf '%s' "p7zip" ;;
        alpine:chntpw) printf '%s' "chntpw" ;;
        alpine:reged) printf '%s' "chntpw" ;;
        alpine:sampasswd) printf '%s' "chntpw" ;;
        alpine:samusrgrp) printf '%s' "chntpw" ;;

        void:qemu) printf '%s' "qemu" ;;
        void:qemu_aarch64) printf '%s' "qemu" ;;
        void:qemu_utils) printf '%s' "qemu" ;;
        void:qemu_nbd) printf '%s' "qemu" ;;
        void:ovmf) printf '%s' "ovmf" ;;
        void:aavmf) printf '%s' "" ;;
        void:virt_viewer) printf '%s' "virt-viewer" ;;
        void:xephyr) printf '%s' "xorg-server-xephyr" ;;
        void:dosfstools) printf '%s' "dosfstools" ;;
        void:util_linux) printf '%s' "util-linux" ;;
        void:coreutils) printf '%s' "coreutils" ;;
        void:findutils) printf '%s' "findutils" ;;
        void:systemd_container) printf '%s' "" ;;
        void:swtpm) printf '%s' "swtpm" ;;
        void:ntfs_3g) printf '%s' "ntfs-3g" ;;
        void:ntfs_format) printf '%s' "ntfs-3g" ;;
        void:wine) printf '%s' "wine" ;;
        void:skopeo) printf '%s' "skopeo" ;;
        void:wimlib) printf '%s' "wimlib" ;;
        void:gdisk) printf '%s' "gptfdisk" ;;
        void:http_client) printf '%s' "curl" ;;
        void:efibootmgr) printf '%s' "efibootmgr" ;;
        void:tar) printf '%s' "tar" ;;
        void:zstd) printf '%s' "zstd" ;;
        void:iconv) printf '%s' "glibc" ;;
        void:jq) printf '%s' "jq" ;;
        void:sevenzip) printf '%s' "p7zip" ;;
        void:chntpw) printf '%s' "chntpw" ;;
        void:reged) printf '%s' "chntpw" ;;
        void:sampasswd) printf '%s' "chntpw" ;;
        void:samusrgrp) printf '%s' "chntpw" ;;

        *) printf '%s' "" ;;
    esac
}

logical_present() {
    local logical="$1"

    case "$logical" in
        qemu) have qemu-system-x86_64 ;;
        qemu_aarch64) have qemu-system-aarch64 ;;
        qemu_utils) have qemu-img ;;
        qemu_nbd) have qemu-nbd ;;
        ovmf) ovmf_available ;;
        aavmf) aavmf_available ;;
        virt_viewer) have remote-viewer || have virt-viewer || have spicy ;;
        xephyr) have Xephyr ;;
        dosfstools) have mkfs.vfat ;;
        util_linux) have lsblk && have mountpoint && have runuser && have umount ;;
        coreutils)
            have truncate && have mktemp && have nproc && have chroot &&
                have sha256sum
            ;;
        findutils) have find ;;
        systemd_container) have systemd-nspawn ;;
        skopeo) have skopeo ;;
        wimlib) have wimlib-imagex || have wimapply ;;
        gdisk) have sgdisk ;;
        http_client) have curl || have wget ;;
        efibootmgr) have efibootmgr ;;
        tar) have tar ;;
        zstd) have zstd ;;
        iconv) have iconv ;;
        jq) have jq ;;
        sevenzip) have 7z || have 7za || have 7zz ;;
        swtpm) have swtpm ;;
        pwsh) have pwsh || have powershell ;;
        ntfs_3g) have mount.ntfs || grep -qw ntfs3 /proc/filesystems 2>/dev/null ;;
        ntfs_format) have mkfs.ntfs ;;
        wine) have wine && have wineboot ;;
        chntpw) have chntpw ;;
        reged) have reged ;;
        sampasswd) have sampasswd ;;
        samusrgrp) have samusrgrp ;;
        *) return 1 ;;
    esac
}

install_packages() {
    local -a packages=("$@")
    ((${#packages[@]} > 0)) || return 0

    info "$(t installing_dependencies "${packages[*]}")"

    case "$VED_PKG_FAMILY" in
        debian)
            export DEBIAN_FRONTEND=noninteractive
            apt-get update || die "$(t install_failed "apt-get update")"
            apt-get install -y --no-install-recommends "${packages[@]}" ||
                die "$(t install_failed "apt-get install")"
            ;;
        fedora)
            dnf install -y "${packages[@]}" || die "$(t install_failed "dnf install")"
            ;;
        arch)
            pacman -S --needed --noconfirm "${packages[@]}" ||
                die "$(t install_failed "pacman -S")"
            ;;
        suse)
            zypper --non-interactive install "${packages[@]}" ||
                die "$(t install_failed "zypper install")"
            ;;
        alpine)
            apk add "${packages[@]}" || die "$(t install_failed "apk add")"
            ;;
        void)
            xbps-install -Sy "${packages[@]}" ||
                die "$(t install_failed "xbps-install")"
            ;;
        *)
            die "$(t pkg_manager_unknown)"
            ;;
    esac
}

ensure_dependencies() {
    local -a required=() optional=()
    local logical package
    local -A seen=()

    case "$VED_BACKEND" in
        qemu)
            required=(qemu ovmf dosfstools util_linux coreutils findutils)
            optional=(virt_viewer swtpm)
            if [[ "$VED_ARCH" == "aarch64" ]]; then
                required+=(qemu_aarch64 aavmf)
            fi
            ;;
        chroot)
            required=(util_linux coreutils findutils)
            optional=(dosfstools xephyr)
            ;;
        nspawn)
            required=(systemd_container util_linux coreutils findutils)
            optional=(dosfstools xephyr)
            ;;
        docker)
            required=(skopeo tar util_linux coreutils findutils)
            optional=(zstd xephyr)
            ;;
        install)
            required=(util_linux coreutils findutils dosfstools ntfs_3g ntfs_format wimlib http_client efibootmgr)
            optional=(gdisk)
            ;;
        install_config)
            required=(util_linux coreutils findutils ntfs_3g reged chntpw sampasswd)
            ;;
        snapshot)
            required=(util_linux coreutils findutils ntfs_3g tar)
            optional=(zstd)
            ;;
        drivers)
            case "${VED_DRIVERS_ACTION,,}" in
                list)
                    required=(findutils)
                    ;;
                download|driverdex)
                    required=(coreutils findutils)
                    optional=(iconv jq sevenzip http_client)
                    if [[ "${VED_DRIVERDEX_SEARCH_ONLY:-0}" -eq 0 ]]; then
                        required+=(ntfs_3g)
                        if [[ "${VED_DRIVERDEX_DOWNLOAD_ONLY:-0}" -eq 0 ]]; then
                            required+=(util_linux reged)
                        fi
                    fi
                    ;;
                *)
                    required=(util_linux coreutils findutils ntfs_3g reged)
                    optional=(iconv)
                    ;;
            esac
            ;;
        uefi)
            required=(efibootmgr)
            ;;
        powershell)
            # pwsh is intentionally NOT auto-installed: most distributions
            # (Fedora included) do not ship it in their default repositories.
            # The backend detects it and prints distribution-specific steps.
            required=(util_linux coreutils findutils ntfs_3g)
            if [[ "$VED_SHELL" == "cmd" || "${VED_UPDATE_MANUAL:-0}" -eq 1 ]]; then
                required+=(wine chntpw)
            fi
            if [[ "$VED_UPDATE_VM" -eq 1 ]]; then
                required+=(http_client qemu_utils qemu_nbd dosfstools iconv)
                case "$(uname -m)" in
                    aarch64|arm64) required+=(qemu_aarch64 aavmf) ;;
                    *) required+=(qemu ovmf) ;;
                esac
            elif [[ "$VED_UPDATE_AUTO" -eq 1 ]]; then
                required+=(http_client efibootmgr iconv)
            fi
            ;;
    esac

    for logical in "${required[@]}"; do
        if ! logical_present "$logical"; then
            package="$(package_name "$logical")"
            if [[ -n "$package" && -z "${seen[$package]:-}" ]]; then
                required+=("package:$package")
                seen["$package"]=1
            fi
        fi
    done

    local -a missing_packages=()
    for logical in "${required[@]}"; do
        if [[ "$logical" == package:* ]]; then
            missing_packages+=("${logical#package:}")
        fi
    done

    if ((${#missing_packages[@]} > 0)); then
        if [[ "$VED_NO_INSTALL" -eq 1 ]]; then
            die "$(t missing_packages "${missing_packages[*]}")"
        fi
        install_packages "${missing_packages[@]}"
    fi

    local -a optional_packages=()
    seen=()
    for logical in "${optional[@]}"; do
        if ! logical_present "$logical"; then
            package="$(package_name "$logical")"
            if [[ -n "$package" && -z "${seen[$package]:-}" ]]; then
                optional_packages+=("$package")
                seen["$package"]=1
            fi
        fi
    done

    if ((${#optional_packages[@]} > 0)) && [[ "$VED_NO_INSTALL" -eq 0 ]]; then
        (install_packages "${optional_packages[@]}") >/dev/null 2>&1 || true
    fi

    for logical in "${required[@]}"; do
        [[ "$logical" == package:* ]] && continue
        logical_present "$logical" ||
            die "$(t missing_packages "$logical")"
    done

    info "$(t dependencies_ready)"
}

# PowerShell is not available in the default repositories of most distributions
# (notably Fedora/RHEL). ved never tries to install it automatically: it prints
# these instructions instead, so a failed dnf transaction cannot abort the run.
powershell_install_hint() {
    case "${VED_PKG_FAMILY:-unknown}" in
        fedora)
            cat <<'EOF'
PowerShell is not in Fedora's default repositories. Add Microsoft's repository
once, then install it:

  curl -fsSL -O https://packages.microsoft.com/config/rhel/9/packages-microsoft-prod.rpm
  sudo rpm -i packages-microsoft-prod.rpm
  sudo dnf install -y powershell

Or use the already-available Wine shell instead:  --shell cmd
Details: https://learn.microsoft.com/powershell/scripting/install/install-rhel
EOF
            ;;
        debian)
            cat <<'EOF'
PowerShell is usually not in the default apt repositories. Add Microsoft's
repository once, then install it (Debian 12 example):

  wget -q https://packages.microsoft.com/config/debian/12/packages-microsoft-prod.deb
  sudo dpkg -i packages-microsoft-prod.deb
  sudo apt-get update
  sudo apt-get install -y powershell

Or use the Wine shell instead:  --shell cmd
Details: https://learn.microsoft.com/powershell/scripting/install/install-debian
EOF
            ;;
        arch)
            cat <<'EOF'
PowerShell 7 is in the AUR as 'powershell-bin' (for example with yay):

  yay -S powershell-bin

Or use the Wine shell instead:  --shell cmd
EOF
            ;;
        suse)
            cat <<'EOF'
Add Microsoft's repository, then install PowerShell:

  sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc
  sudo zypper addrepo https://packages.microsoft.com/config/sles/15/prod.repo
  sudo zypper install powershell

Or use the Wine shell instead:  --shell cmd
EOF
            ;;
        *)
            cat <<'EOF'
Install PowerShell 7 ('pwsh') from your distribution or from:
  https://learn.microsoft.com/powershell/scripting/install/installing-powershell-on-linux

Or use the Wine shell instead:  --shell cmd
EOF
            ;;
    esac
}
