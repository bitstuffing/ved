VED_MESSAGES+=(
    [warn_prefix]="WARNING:"
    [error_prefix]="ERROR:"
    [unknown_option]="Unknown option: %s"
    [unexpected_argument]="Unexpected argument: %s"
    [config_missing]="Configuration file not found: %s"
    [root_required]="This script must be run with administrator privileges."
    [rerun_sudo]="Rerunning the script with sudo..."
    [sudo_password_prompt]="Administrator password: "
    [sudo_password_incorrect]="Incorrect password, try again."
    [sudo_failed]="Could not obtain administrator privileges."
    [gui_user_error]="The graphical session user could not be identified."
    [execute_from_session]="Run the script from a normal graphical desktop session."
    [runtime_missing]="The graphical session runtime directory does not exist: %s"
    [runtime_prepare_failed]="Could not create the graphical runtime directory: %s"
    [guest_uid_mismatch]="The guest user UID (%s) differs from the host UID (%s); using the host display may fail. Try --gui nested."
    [missing_command]="Required command not found: %s"
    [missing_file]="Required file not found: %s"
    [cleanup]="Cleaning temporary files..."
    [cleanup_done]="Cleanup completed."
    [keeping_temp]="Temporary files were kept in: %s"
    [backend_invalid]="Invalid backend: %s"
    [guest_os_invalid]="Invalid guest operating system: %s"
    [storage_invalid]="Invalid storage mode: %s"
    [display_invalid]="Invalid display mode: %s"
    [accel_invalid]="Invalid acceleration mode: %s"
    [tpm_invalid]="Invalid TPM mode: %s"
    [unknown_language]="Unsupported language: %s"
    [usage]="ved - Virtual External Devices

Usage:
  ved [options]

Run without options for an interactive menu.

Backends:
  qemu                  Run a physical disk, partition or disk image in QEMU/KVM
  chroot                Mount an installed Linux system and enter it with chroot
  nspawn                Mount an installed Linux system and run it with systemd-nspawn
  docker                Download an OCI image and run its rootfs with chroot
  powershell            Mount a Windows partition and open pwsh or cmd (no VM)
  install               Apply a Windows image to a partition with wimlib (no VM)
  install-config        Enable an offline administrator and skip OOBE on an existing Windows install
  snapshot              Back up or restore a Windows partition (files or raw image)
  drivers               Audit Windows drivers and stage local or verified DriverDex packages
  uefi                  Inspect and delete UEFI boot entries with efibootmgr

Common options:
  -b, --backend NAME    qemu, chroot, nspawn, docker, powershell, install, install-config, snapshot, drivers or uefi (default: qemu)
  -L, --lang CODE       Language code: en, es (default: from the environment)
  -d, --disk DEVICE     Physical disk, for example /dev/nvme0n1
  -i, --image REF       Disk image file (QEMU) or OCI image reference (Docker)
  -p, --partition DEV   Linux root partition (chroot/nspawn) or Windows partition
      --esp DEVICE      EFI system partition (auto-detected by default)
      --os TYPE         auto, linux or windows (default: auto)
      --efi-loader PATH EFI loader relative to the ESP, or empty for the UEFI menu
      --storage MODE    temp or persistent (default: ask)
      --ram SIZE        Memory size, for example 8G or 8192M
      --cpus N          Number of virtual CPUs
      --accel MODE      auto, kvm or tcg (default: auto)
      --tpm             Enable TPM passthrough or a software TPM
      --no-tpm          Disable the TPM
      --secure-boot     Use the Secure Boot OVMF firmware
      --boot-menu       Show the QEMU boot menu (default)
      --no-boot-menu    Hide the QEMU boot menu
      --network MODE    user or none (default: user)
      --usb VID:PID     Pass a USB device to the VM; can be repeated
      --usb-auto MODE   auto: pass webcam and Bluetooth, offer phones; all:
                        also pass phones; none: disable (default: auto)
      --no-usb          Do not auto-detect USB devices
      --reset-bluetooth VID:PID
                        Reset a USB device shortly after the VM starts
      --display MODE    auto, spice-gl, spice, gtk-gl, gtk, sdl, vnc or none
      --gl              Force OpenGL acceleration
      --no-gl           Disable OpenGL acceleration
      --render-node DEV Force a DRM render node, for example /dev/dri/renderD128
      --user NAME       User to use inside a chroot or nspawn container
  -c, --command CMD     Command to run in the chroot, nspawn or powershell backend
      --shell NAME      powershell backend: pwsh, cmd or update (default: pwsh)
      --windows-write   Mount the Windows partition read-write (default: read-only)
      --windows-ro      Force read-only (useful to override a config file)
      --windows-drive L Drive letter for the partition in pwsh (default: C)
      --iso PATH|URL    Windows ISO path or direct download URL (install backend)
      --wim PATH        install.wim / install.esd path (install backend)
      --target-partition DEV
                        Windows partition (install / install-config / snapshot / drivers backend)
      --edition INDEX|NAME
                        Windows edition to apply (install backend)
      --install-user NAME
                        Windows user to enable/promote, or create on first boot (install-config backend)
      --install-password-file FILE
                        Password for that first-boot account (install-config backend)
      --format-target   Wipe and format the target NTFS partition before applying
      --prepare-disk    Create GPT EFI+MSR+Windows partitions (erases the disk)
      --no-bcd          Do not create Windows boot files / BCD
      --apply-mode MODE auto, volume or directory (default: auto)
      --bcd-sys PATH    Use a local BCD-SYS tool instead of downloading it
      --install-storage DIR
                        Directory for the downloaded ISO and BCD-SYS AppImage
      --snapshot-action ACTION
                        snapshot backend: backup, restore or list
      --snapshot-mode MODE
                        snapshot backup format: files (tar) or raw (dd image)
      --snapshot-name NAME
                        Name for a new snapshot or the snapshot to restore
      --snapshot-storage DIR
                        Snapshot directory (default: ~/.local/share/ved/windows/snapshots)
      --snapshot-partition DEV
                        Windows partition for the snapshot backend
      --list-snapshots   List stored snapshots and exit
      --restore NAME     Restore a snapshot by name or id (implies snapshot backend)
      --snapshot-compress
                        Compress snapshots with zstd when available (default)
      --snapshot-no-compress
                        Store uncompressed tar/img files
      --drivers-action ACTION
                        drivers backend: scan, install, list or download
      --driver-dir DIR  Directory with local Windows driver INF files
      --drivers-storage DIR
                        Driver report directory (default: ~/.local/share/ved/windows/drivers)
      --drivers-partition DEV
                        Windows partition for the drivers backend
      --list-driver-reports
                        List saved driver reports and exit
      --install-drivers Stage drivers from --driver-dir (implies drivers backend)
      --driverdex       Download missing drivers from DriverDex and stage them
                        (aliases: --download-drivers, --driverdex-download)
      --search-drivers  Search DriverDex and show candidates without downloading
                        (alias: --driverdex-search)
      --driverdex-search-only
                        With --driverdex, search and report only; never download packages
      --driverdex-report FILE
                        Driver report to read (default: newest report)
      --driverdex-cache DIR
                        DriverDex index/manifest cache (default: ~/.cache/ved/driverdex)
      --driverdex-output DIR
                        Downloaded/extracted driver directory
      --driverdex-max-candidates N
                        Packages to try per hardware ID (0 = all, default: 10)
      --driverdex-start N
                        Zero-based index of the first hardware ID to process
      --driverdex-end N  One-based index of the last hardware ID to process
      --driverdex-refresh
                        Refresh the DriverDex index and manifests
      --driverdex-download-only
                        Download and extract packages without staging them
      --boot-entry BootXXXX
                         Delete this UEFI boot entry (uefi backend; comma-separated list allowed)
      --delete-windows-entries
                         Delete all detected Windows Boot Manager entries (uefi backend)
      --uefi-list        Only list UEFI boot entries (uefi backend)
      --auto            Windows Update: check, download, reboot into Windows,
                        apply the update and reboot back into Linux
      --auto-vm         Windows Update in QEMU/KVM: stage updates, boot a copy of
                        Windows in a VM, apply them and keep Linux running
      --kb KB[,KB]      Restrict the automatic catalog search to specific KB(s)
                        (implies --auto)
      --update-status   Print the result of the last automatic Windows Update
      --update-manual   Open a manual update/repair console with Windows tools
                        (implies --windows-write unless --windows-ro is set)
      --graphical       Bind the host display and audio into chroot/nspawn
      --boot            Boot the guest with systemd-nspawn instead of a command
      --session MODE    chroot/nspawn: shell, app, desktop or system (default: ask)
      --app CMD         Run a single graphical application (implies --session app)
      --gui TARGET      Draw the graphical session on the host or in a nested
                        Xephyr window: host or nested (default: ask)
      --nested          Shortcut for --gui nested
      --arch ARCH       QEMU guest / Docker image architecture: auto, x86_64 or aarch64
      --docker-storage DIR
                        Persistent OCI image and rootfs storage directory
      --docker-reset    Rebuild the Docker rootfs from its image layers
      --docker-list     List cached Docker/OCI images
      --docker-prune    Remove cached images that have no saved rootfs

Other options:
      --config FILE     Load a configuration file before applying options
      --no-install      Do not install missing packages
  -y, --yes             Answer yes to confirmation prompts
  -n, --dry-run         Print the QEMU command instead of running it
      --keep-temp       Keep temporary files after exit
  -v, --verbose         Show debugging output
  -h, --help            Show this help
  -V, --version         Show the version"
    [select_backend]="Choose a backend:"
    [select_action]="What do you want to do?"
    [select_backend_prompt]="Option [1]: "
    [backend_qemu]="Start it as a virtual machine (QEMU/KVM)"
    [backend_chroot]="Enter an installed Linux system (chroot)"
    [backend_nspawn]="Run an installed Linux system as a container (systemd-nspawn)"
    [backend_powershell]="Open PowerShell or cmd on a Windows partition (no VM)"
    [backend_docker]="Download a Docker/OCI image and run it as a chroot environment"
    [select_session]="What do you want to launch inside the system?"
    [session_shell]="An interactive shell"
    [session_app]="A single graphical application"
    [session_desktop]="A full desktop session"
    [session_system]="Boot the whole system (init/systemd)"
    [select_session_prompt]="Option [1]: "
    [select_gui_target]="Where should the graphical session be shown?"
    [gui_target_host]="On the current desktop (host display)"
    [gui_target_nested]="In a separate nested window (Xephyr)"
    [select_gui_target_prompt]="Option [1]: "
    [select_arch]="Guest architecture:"
    [arch_x86_64]="x86_64 / amd64 (PC)"
    [arch_aarch64]="aarch64 / arm64 (ARM, Raspberry Pi)"
    [arch_auto]="Detect automatically"
    [select_arch_prompt]="Option [1]: "
    [app_command_prompt]="Application to run, for example firefox: "
    [app_command_missing]="No application was specified for --session app."
    [desktop_session_missing]="No desktop session was found inside the system."
    [desktop_session_incompatible]="No desktop session compatible with the selected display target was found inside the system."
    [desktop_sessions_available]="Available desktop environments:"
    [desktop_session_prompt]="Which environment should be started? [1]: "
    [gnome_no_x11_nested]="GNOME %s has no X11 session support; using the host display instead."
    [gnome_using_devkit]="GNOME %s detected; starting the shell with mutter-devkit on the host display."
    [gnome_devkit_missing]="GNOME %s needs mutter-devkit in the guest (mutter-dev-bin on Ubuntu); its X11 session will not work."
    [wayland_socket_unavailable]="Could not export the host Wayland socket into the guest runtime; falling back to X11."
    [guest_hostname_missing]="Could not read a valid hostname from the guest /etc/hostname; the session may still appear as the host."
    [guest_hostname_set_failed]="Could not set the guest hostname to %s in its UTS namespace."
    [uts_unshare_unavailable]="unshare --uts is not available; the guest desktop may still appear as the host."
    [uts_unshare_failed]="Could not create an isolated UTS namespace; continuing without hostname isolation."
    [guest_system_bus_failed]="Could not start the guest's own system D-Bus; GNOME Shell may not work correctly."
    [login1_stub_failed]="Could not provide org.freedesktop.login1 / org.gnome.DisplayManager on the guest system bus; GNOME Shell may report session errors."
    [memlock_raise_failed]="Could not raise the locked-memory limit; the guest's libgcrypt FIPS switch is masked and systemd-nspawn will still set RLIMIT_MEMLOCK for graphical sessions."
    [guest_fips_mask_failed]="Could not mask /etc/gcrypt/fips_enabled in the guest; GNOME Keyring may abort in FIPS mode."
    [system_needs_nspawn]="Booting a full system needs systemd-nspawn, which is not installed."
    [system_using_nspawn]="Booting the full system through systemd-nspawn..."
    [nested_unavailable]="Xephyr is not available; using the host display instead."
    [nested_no_host_display]="No host display was found for the nested window; using the host display."
    [nested_started]="Nested display started on %s."
    [nested_software_gl]="Xephyr has no DRI3; the nested session will use software rendering."
    [nested_failed]="The nested display could not be started; using the host display."
    [platform_unknown]="Unsupported distribution: %s"
    [pkg_manager_unknown]="No supported package manager was found."
    [installing_dependencies]="Installing packages: %s"
    [dependencies_ready]="Dependencies are ready."
    [install_failed]="Package installation failed: %s"
    [missing_packages]="Missing packages and --no-install was requested: %s"
    [kvm_missing]="Hardware virtualization is not available; using TCG (slow)."
    [kvm_enabled]="KVM acceleration is enabled."
    [no_disks]="No physical disks were found."
    [available_disks]="Available disks:"
    [select_disk]="Which disk do you want to use? [1]: "
    [invalid_selection]="Invalid selection."
    [selected_disk]="Selected disk:"
    [disk_missing]="The selected disk does not exist: %s"
    [no_partitions]="No usable Linux partitions were found on: %s"
    [available_partitions]="Available Linux root partitions:"
    [select_partition]="Which root partition do you want to use? [1]: "
    [selected_partition]="Selected partition:"
    [partition_missing]="The selected partition does not exist: %s"
    [mounted_disk]="One or more partitions on this disk are mounted:"
    [windows_mounted_partition]="Windows partition %s is mounted read-write at %s. Unmount it before booting this disk in QEMU/KVM; Linux mounts on the same disk are ignored."
    [no_efi]="No EFI system partition was found on: %s"
    [detected_efi]="Detected EFI system partition:"
    [efi_missing]="The selected EFI partition does not exist: %s"
    [mounting_source]="Mounting the original EFI partition read-only..."
    [efi_mount_reused]="Reusing the existing EFI mount %s at %s."
    [luks_partition]="Partition %s is a LUKS encrypted partition. Please unlock it first (cryptsetup luksOpen) and use the mapped device."
    [lvm_partition]="Partition %s is an LVM physical volume. Please activate the volume group (vgchange -ay) and use the logical volume device."
    [efi_loaders]="Detected EFI loaders:"
    [no_loaders]="No EFI loaders were found in: %s"
    [uefi_menu]="Show the QEMU UEFI menu"
    [select_loader]="Which loader do you want to use? [1]: "
    [selected_loader]="Selected EFI loader:"
    [loader_missing]="The selected loader does not exist: %s"
    [invalid_efi_loader]="Invalid EFI loader path: %s"
    [system_memory]="System memory:"
    [total_memory]="Total memory: %s MiB"
    [available_memory]="Available memory: approximately %s MiB"
    [recommended_memory]="Recommended VM memory: %sG"
    [select_memory]="How much memory do you want to assign? [%sG]: "
    [invalid_memory]="Invalid format. Use, for example: 8G, 16G or 8192M."
    [processors]="Processors:"
    [total_processors]="Total: %s"
    [available_processors]="Currently available: %s"
    [recommended_processors]="Recommended VM CPUs: %s"
    [select_cpus]="How many CPUs do you want to assign? [%s]: "
    [invalid_cpus]="Invalid number. Enter a value between 1 and %s."
    [configuration]="Selected configuration:"
    [backend_label]="Backend: %s"
    [disk_label]="Disk: %s"
    [image_label]="Image: %s"
    [partition_label]="Partition: %s"
    [efi_label]="EFI: %s"
    [ram_label]="RAM: %s"
    [cpu_label]="CPUs: %s"
    [storage_label]="Storage: %s"
    [display_label]="Display: %s"
    [accel_label]="Acceleration: %s"
    [gl_label]="OpenGL: %s"
    [render_label]="Render node: %s"
    [network_label]="Network: %s"
    [guest_label]="Guest: %s"
    [secure_boot_label]="Secure Boot: %s"
    [graphical_label]="Graphical session: %s"
    [session_label]="Launch: %s"
    [gui_label]="Display: %s"
    [arch_label]="Architecture: %s"
    [value_enabled]="enabled"
    [value_disabled]="disabled"
    [value_kvm]="KVM (hardware)"
    [value_tcg]="TCG (software, slow)"
    [yes_value]="yes"
    [tmp_label]="Temporary files: %s"
    [image_missing]="The disk image does not exist: %s"
    [image_format_unknown]="Unknown image format for: %s"
    [image_and_disk]="Use either --image or --disk, not both."
    [network_invalid]="Invalid network mode: %s"
    [storage_mode]="Storage mode:"
    [temporary_storage]="Temporary: discard changes when exiting"
    [persistent_storage]="Persistent: save changes to the disk"
    [select_storage]="Option [1]: "
    [temporary_selected]="Temporary mode selected."
    [persistent_selected]="Persistent mode selected."
    [persistent_warning]="WARNING: changes will be written directly to the physical disk."
    [confirm_persistent]="Continue? [y/N]: "
    [confirm_yes]="Continue? [Y/n]: "
    [invalid_option]="Invalid option."
    [session_invalid]="Invalid session mode: %s"
    [gui_target_invalid]="Invalid display target: %s"
    [arch_invalid]="Invalid architecture: %s"
    [aborted]="Aborted."
    [creating_esp]="Creating temporary virtual EFI partition..."
    [copying_efi]="Copying EFI files..."
    [creating_vars]="Creating temporary UEFI NVRAM..."
    [creating_tpm]="Starting software TPM..."
    [tpm_passthrough]="Using hardware TPM passthrough."
    [tpm_swtpm]="Using a software TPM emulator."
    [tpm_disabled]="TPM disabled."
    [tpm_missing]="No hardware TPM or swtpm was found; TPM disabled."
    [tpm_in_use]="The software TPM is already in use by another VM."
    [secure_boot_enabled]="Secure Boot firmware selected."
    [arch_detected]="Detected guest architecture: %s"
    [cross_arch_tcg]="Emulating %s with TCG (slow)."
    [aarch64_qemu_missing]="qemu-system-aarch64 was not found; install it to run ARM images."
    [aavmf_missing]="ARM UEFI firmware (AAVMF/edk2-aarch64) was not found; install it to boot ARM images."
    [aavmf_secure_missing]="Secure Boot for ARM needs secure AAVMF code and variables firmware; install the secure AAVMF/edk2-aarch64 package."
    [no_render_node]="No DRM render node was found; OpenGL disabled."
    [render_node]="OpenGL render node: %s"
    [gl_disabled]="OpenGL acceleration disabled."
    [starting_qemu]="Starting QEMU..."
    [qemu_command]="QEMU command:"
    [waiting_spice]="Waiting for the SPICE server..."
    [spice_ready]="QEMU is listening on the SPICE socket."
    [spice_error]="The SPICE socket could not be created: %s"
    [qemu_failed]="QEMU could not be started."
    [qemu_log]="QEMU log: %s"
    [qemu_stopped]="QEMU stopped."
    [qemu_running]="QEMU is running. Close the window or press Ctrl+C to stop it."
    [headless_running]="QEMU is running headless. Press Ctrl+C to stop it."
    [no_display]="No usable display mode was found. Try --display none or install a viewer."
    [trying_display]="Trying display mode: %s"
    [display_fallback]="Display mode failed; trying the next option."
    [display_active]="Active display mode: %s"
    [gl_active]="OpenGL acceleration active on: %s"
    [connecting_viewer]="Connecting with the graphical viewer..."
    [graphical_user]="Graphical user: %s"
    [resize_hint]="You can resize the window."
    [no_viewer]="No SPICE viewer was found. Connect manually to: %s"
    [viewer_failed]="The viewer exited; the VM is still running. Press Ctrl+C to stop it."
    [vnc_listening]="VNC is listening on 127.0.0.1:5900."
    [guest_os_linux]="Linux guest detected."
    [guest_os_windows]="Windows guest detected."
    [guest_os_unknown]="Could not detect the guest operating system; assuming Linux."
    [guest_os_forced]="Guest operating system forced to: %s"
    [usb_passthrough]="Passing USB device to the VM: %s"
    [usb_not_found]="USB device not found; skipping: %s"
    [usb_invalid]="Invalid USB identifier (expected VID:PID): %s"
    [usb_auto_webcam]="Auto-detected webcam: %s"
    [usb_auto_bluetooth]="Auto-detected Bluetooth adapter: %s"
    [usb_auto_android]="Passing Android device: %s"
    [usb_offer_android]="Pass Android device \"%s\" to the VM? [Y/n]: "
    [usb_skipped]="USB device skipped: %s"
    [usb_auto_disabled]="USB auto-detection disabled."
    [usb_auto_invalid]="Invalid USB auto mode: %s"
    [usb_label]="USB: %s"
    [bluetooth_reset]="Resetting USB device: %s"
    [bluetooth_not_found]="USB device to reset was not found: %s"
    [bluetooth_reset_done]="USB device reset completed: %s"
    [audio_enabled]="Audio enabled with driver: %s"
    [audio_disabled]="Audio disabled."
    [chroot_mounting]="Mounting the Linux root partition..."
    [chroot_ready]="Linux root is ready at: %s"
    [chroot_entering]="Entering chroot as user: %s"
    [chroot_command]="Running command in chroot: %s"
    [chroot_shell]="Opening an interactive shell in the chroot."
    [chroot_graphical]="Binding the host display and audio into a private runtime directory."
    [chroot_security_warning]="chroot is not a security boundary; only use it with a trusted installed system."

    [docker_chroot_warning]="The image is extracted to a normal directory and executed with chroot. This is not a container: there is no Docker daemon, namespace isolation, cgroup or security boundary."
    [docker_skopeo_missing]="skopeo is required to download Docker/OCI images."
    [docker_tar_missing]="tar is required to extract Docker/OCI image layers."
    [docker_image_missing]="No OCI image reference was specified."
    [docker_image_prompt]="OCI image to run, for example alpine:latest: "
    [docker_image_and_disk]="Use either --image or --disk/--partition, not both."
    [docker_pulling]="Downloading OCI image %s..."
    [docker_image_cached]="Using cached OCI image %s."
    [docker_pull_failed]="Could not download OCI image %s."
    [docker_metadata_failed]="Could not read the OCI image configuration."
    [docker_image_removed]="Removed unused cached image %s."
    [docker_system_unsupported]="Booting a full system is not supported for Docker images; use chroot or nspawn instead."
    [docker_platform_mismatch]="OCI image platform %s does not match this host (%s)."
    [docker_zstd_missing]="zstd is required to extract this Docker/OCI layer."
    [docker_unsafe_layer]="Refusing to extract an unsafe path from an OCI layer: %s"
    [docker_layer_missing]="OCI layer blob is missing: %s"
    [docker_layer_failed]="Could not extract OCI layer %s."
    [docker_layer_apply]="Applying OCI layer %s..."
    [docker_rootfs_reset]="Recreating Docker rootfs %s from image layers."
    [docker_rootfs_failed]="Could not prepare the Docker rootfs."
    [docker_workdir_missing]="The image working directory %s is not present in the rootfs; using / instead."
    [docker_home_prepared]="Created and ownership-fixed the image user's home directory %s."
    [chroot_no_user]="No usable user was found inside the chroot; using root."
    [chroot_unmount]="Unmounting the chroot filesystems..."
    [chroot_bind_failed]="Could not bind-mount: %s"
    [nspawn_missing]="systemd-nspawn is not installed; install systemd-container or systemd."
    [nspawn_starting]="Starting systemd-nspawn..."
    [nspawn_boot]="Booting the container with systemd-nspawn..."
    [nspawn_shell]="Opening an interactive shell in the container."
    [nspawn_command]="Running command in the container: %s"
    [nspawn_graphical]="Binding the host display, audio and GPU into a private runtime directory."
    [nspawn_requires_systemd]="The selected root filesystem does not look like a systemd installation."
    [confirm_run]="Start now? [Y/n]: "
    [no_tty]="This operation needs an interactive terminal, or provide the missing options explicitly."
    [dry_run]="Dry run: the following command would be executed:"
    [auto_value]="auto"
    [press_enter]="Press Enter to continue..."
    [nspawn_stopping]="Stopping container: %s"
    [nspawn_rebooting]="Rebooting container: %s"
    [nspawn_powering_off]="Powering off container: %s"
    [nspawn_status_hint]=" Ctrl+A then: [S]top  [R]eboot  [P]oweroff  [Q]uit ved "
    [nspawn_status_hint_cmd]=" Command mode: [S]top  [R]eboot  [P]oweroff  [Q]uit  [Esc] cancel "
    [nspawn_status_machine]=" Machine: %s  PID: %s "
    [select_shell]="Which Windows shell do you want?"
    [shell_pwsh]="PowerShell 7 (native pwsh, no VM)"
    [shell_cmd]="cmd (Wine compatibility layer, no VM)"
    [shell_update]="Windows Update prep (pwsh with network, stage packages for offline apply)"
    [shell_update_auto]="Automatic Windows Update (check, download, install and reboot; fully closed)"
    [shell_update_auto_vm]="Automatic Windows Update in QEMU/KVM (Linux is never rebooted)"
    [shell_update_manual]="Manual update console (interactive repair tools)"
    [select_shell_prompt]="Option [1]: "
    [shell_invalid]="Invalid Windows shell: %s"
    [shell_user_invalid]="Could not determine the home directory for user: %s"
    [windows_drive_invalid]="Invalid Windows drive letter: %s"
    [windows_update_kb_invalid]="Invalid KB number list: %s"
    [windows_update_powershell_only]="Windows Update options require the powershell backend."
    [windows_update_auto_conflict]="--auto and --update-status cannot be used together."
    [windows_update_auto_shell_conflict]="--auto requires the update shell."
    [windows_update_auto_requires_write]="--auto needs write access to the Windows partition. Do not combine it with --windows-ro."
    [windows_no_partition]="No NTFS or BitLocker partition was found on: %s"
    [windows_partitions]="Detected Windows partitions:"
    [windows_select_partition]="Which Windows partition do you want to use? [1]: "
    [windows_selected_partition]="Selected Windows partition:"
    [windows_mounting]="Mounting the Windows partition..."
    [windows_ready]="Windows partition ready at: %s"
    [windows_mount_failed]="Could not mount the Windows partition: %s"
    [windows_ntfs_inconsistent]="NTFS on %s is inconsistent (\$MFTMirr does not match \$MFT). First run 'sudo ntfsfix %s' on the Linux host to repair the MFT mirror and clear the dirty flag, then boot Windows and run 'chkdsk C: /f /r' from an elevated prompt. Reboot twice before retrying. VED will not write to a damaged filesystem."
    [windows_temp_failed]="Could not prepare the temporary Windows shell directory: %s"
    [windows_bitlocker]="Partition %s is BitLocker-encrypted. Unlock it first (for example with dislocker) and pass the unlocked device with --partition."
    [windows_ntfs_missing]="Neither ntfs-3g nor kernel ntfs3 support is available. Install ntfs-3g."
    [windows_hibernated]="The Windows partition is hibernated or cannot be mounted read-write safely (Fast Startup). Boot Windows once, shut it down cleanly and disable Fast Startup, or leave the partition read-only."
    [windows_writable_warning]="WARNING: changes will be written directly to the Windows partition."
    [windows_write_existing_mount]="The partition is already mounted; read-write settings cannot be changed. Using the existing mount."
    [windows_using_existing_mount]="Using the existing mount point: %s"
    [windows_rw_value]="read-write"
    [windows_ro_value]="read-only"
    [windows_drive_label]="Windows drive: %s"
    [windows_access_label]="Access: %s"
    [shell_label]="Shell: %s"
    [powershell_missing]="PowerShell 7 (pwsh) is not installed."
    [powershell_profile]="Mapping drive %s: to the Windows partition."
    [powershell_shell]="Opening an interactive PowerShell prompt."
    [powershell_command]="Running PowerShell command: %s"
    [powershell_update_shell]="Opening the Windows Update preparation terminal. Updates cannot be applied from Linux; run the generated script after booting Windows."
    [powershell_manual_shell]="Opening the manual update/repair console. Run Show-VedRepairHelp for the available Windows commands."
    [powershell_chntpw_missing]="chntpw is not installed. Install it to list or edit offline Windows users."
    [windows_update_manual_conflict]="--update-manual cannot be combined with --auto, --auto-vm or --update-status."
    [powershell_update_command]="Running Windows Update preparation command: %s"
    [powershell_update_stage_ro]="The Windows partition is read-only; packages will be staged in a temporary directory. Use --windows-write to stage them on the Windows partition."
    [powershell_update_stage_failed]="Could not create the staging directory on the Windows partition: %s"
    [windows_update_dry_run]="Dry run: no packages will be downloaded and the machine will not reboot."
    [windows_update_checking]="Checking the offline Windows build and the Microsoft Update Catalog..."
    [windows_update_discovery_failed]="Could not check or stage the Windows Update packages. See ved-update-discovery.log in the staging directory."
    [windows_update_plan_invalid]="The staged Windows Update plan contains invalid values; nothing was applied."
    [windows_update_up_to_date]="Windows is already at the newest available cumulative update; no reboot is needed."
    [windows_update_found]="Found %s for the offline Windows build. Staging %s package(s)."
    [windows_update_auto_warning]="AUTOMATIC WINDOWS UPDATE: ved will change Windows startup state, reboot into Windows, apply the staged update and reboot back into Linux."
    [windows_update_auto_confirm]="Proceed with the automatic update? [y/N]: "
    [windows_update_apply_ready]="Prepared the elevated Windows startup script: %s"
    [windows_update_http_missing]="curl or wget is required for automatic Windows Update package discovery."
    [windows_update_uefi_missing]="Automatic Windows Update requires UEFI with efibootmgr and a Windows Boot Manager entry."
    [windows_update_efibootmgr_missing]="efibootmgr is required for automatic Windows Update. Install the efibootmgr package, or allow VED to install dependencies."
    [windows_update_boot_entry_missing]="No UEFI Windows Boot Manager entry was found. Check 'efibootmgr -v' and add or repair the Windows boot entry."
    [windows_update_creating_boot_entry]="No Windows Boot Manager entry exists; creating one from the EFI partition of the selected disk..."
    [windows_update_boot_entry_created]="Created UEFI Windows Boot Manager entry: Boot%s"
    [windows_update_boot_entry_create_failed]="Could not create a Windows Boot Manager UEFI entry. Check the EFI partition of the selected disk and run 'efibootmgr -v'."
    [windows_update_boot_entry_dry_run]="A Windows Boot Manager UEFI entry would be created from the selected disk."
    [windows_update_bootnext_busy]="UEFI BootNext is already set to Boot%s; clear it before using --auto."
    [windows_update_boot_entry_found]="Windows Boot Manager UEFI entry: Boot%s"
    [windows_update_setting_bootnext]="Setting one-shot UEFI BootNext to Windows..."
    [windows_update_bootnext_failed]="Could not set UEFI BootNext to the Windows Boot Manager."
    [windows_update_boot_restore_ready]="Saved the original UEFI boot order; a one-shot Linux service will restore it after the return boot."
    [windows_update_boot_restore_unavailable]="Could not prepare automatic boot-order restoration; check UEFI BootOrder if the machine does not return to Linux."
    [windows_update_boot_restore_failed]="Could not prepare the one-shot Linux boot-order restore service."
    [windows_update_rebooting]="Windows Update is staged. Rebooting into Windows now; the machine will return to Linux after the update."
    [windows_update_reboot_failed]="Could not reboot the machine. The Windows startup entry is still prepared."
    [windows_update_gpo_failed]="Could not prepare the one-shot Windows startup script."
    [windows_update_vm_warning]="AUTOMATIC WINDOWS UPDATE IN QEMU/KVM: ved will stage the update, boot a private copy of this disk in a VM and apply it there. The Linux host and its UEFI boot order are not rebooted or changed."
    [windows_update_vm_confirm]="Proceed with the virtual-machine update? [y/N]: "
    [windows_update_vm_discovering]="Checking the offline Windows build and the Microsoft Update Catalog..."
    [windows_update_vm_qemu_missing]="QEMU/KVM and qemu-img are required for the virtual-machine Windows Update mode."
    [windows_update_vm_partition_failed]="Could not determine the byte range of the selected Windows partition."
    [windows_update_vm_bootloader_failed]="Could not find the Windows boot loader in the EFI partition of the selected disk."
    [windows_update_vm_overlay_probe_failed]="Could not inspect the VM result before writing it back. The real Windows partition was not modified."
    [windows_update_vm_creating_overlay]="Creating a QEMU copy-on-write overlay of %s..."
    [windows_update_vm_esp_ready]="Prepared a temporary virtual EFI partition for the VM."
    [windows_update_vm_starting]="Starting Windows in QEMU/KVM. Wait for the update to finish and the VM to shut down..."
    [windows_update_vm_waiting_shutdown]="The graphics viewer was closed. Waiting for Windows to shut the VM down..."
    [windows_update_vm_shutdown_timeout]="Timed out waiting for Windows to shut down; stopping the VM."
    [windows_update_vm_no_qemu]="The virtual machine did not finish cleanly."
    [windows_update_vm_merging]="Applying %s changed disk range(s) back to the Windows partition..."
    [windows_update_vm_restoring]="The VM update did not complete; restoring the original Windows partition."
    [windows_update_vm_no_status]="The VM did not write a Windows Update result. The original partition was restored."
    [windows_update_vm_log_saved]="Saved guest update log to %s for inspection."
    [windows_update_vm_no_merge]="VM result was not successful (%s); the real Windows partition was not modified."
    [windows_update_vm_failed]="Automatic Windows Update in QEMU/KVM failed. The host was not rebooted."
    [windows_update_vm_success]="Automatic Windows Update in QEMU/KVM completed. The Linux host was not rebooted."
    [windows_update_status_title]="Last automatic Windows Update result:"
    [windows_update_no_status]="No automatic Windows Update status file was found on the Windows partition."
    [wine_needs_user]="Wine cannot run as root. Run ved with sudo from your normal user account to use the cmd shell."
    [wine_prefix_failed]="The Wine prefix could not be initialized; cmd may not start."
    [cmd_shell]="Opening an interactive cmd prompt (Wine). The Windows partition is drive W:."
    [cmd_command]="Running cmd command: %s"

    [backend_install]="Install Windows on a disk partition (wimlib, no VM)"
    [backend_install_config]="Configure an existing Windows install (offline admin / OOBE)"
    [backend_snapshot]="Back up or restore a Windows partition (files or raw image)"
    [backend_drivers]="Audit Windows drivers and install local or DriverDex packages"
    [backend_uefi]="Inspect and delete UEFI boot entries (efibootmgr)"
    [install_select_disk]="Which disk do you want to install Windows on?"
    [install_disk_warning]="WARNING: the selected partition will be overwritten. Back up your data first."
    [install_select_partition]="Which partition should receive Windows?"
    [install_select_esp]="Which EFI system partition should receive the boot files?"
    [install_no_partitions]="No partitions were found on %s. A GPT layout will be created instead."
    [install_prepare_option]="Create a new GPT layout (EFI + MSR + Windows) and erase the disk"
    [install_preparing_partitions]="Preparing GPT partitions on %s..."
    [install_wiping_disk]="Wiping filesystem signatures on %s..."
    [install_creating_partitions]="Creating GPT partitions on %s..."
    [install_refresh_partitions]="Refreshing the partition table on %s..."
    [install_partitions_ready]="Prepared EFI partition %s and Windows partition %s."
    [install_select_source]="Where should the Windows image come from?"
    [install_source_local_iso]="A local Windows ISO file"
    [install_source_url]="Download a Windows ISO from a URL"
    [install_source_wim]="A local install.wim / install.esd file"
    [install_source_cached]="Use already downloaded ISO: %s"
    [install_format_target_prompt]="Format the target partition before applying the image? [Y/n]: "
    [install_iso_prompt]="Windows ISO path: "
    [install_url_prompt]="Direct ISO download URL: "
    [install_wim_prompt]="install.wim or install.esd path: "
    [install_source_missing]="No Windows ISO, URL or WIM file was specified."
    [install_source_conflict]="Use either --iso or --wim, not both."
    [install_iso_missing]="The Windows ISO does not exist or is not readable: %s"
    [install_iso_cached]="Using the downloaded Windows ISO: %s"
    [install_reuse_cached]="Reuse the previously downloaded ISO %s? [Y/n]: "
    [install_redownloading]="Deleting the cached ISO and downloading it again: %s"
    [install_resuming_download]="Resuming the interrupted download: %s"
    [install_cached_url_changed]="The cached file %s was downloaded from a different URL."
    [install_mounting_iso]="Mounting the Windows ISO read-only..."
    [install_wim_in_iso_missing]="No sources/install.wim or sources/install.esd was found in: %s"
    [install_wim_missing_file]="The WIM/ESD file does not exist or is not readable: %s"
    [install_wimlib_missing]="wimlib-imagex (or wimapply) is required to install Windows from Linux."
    [install_wiminfo_failed]="Could not read the Windows images in: %s"
    [install_no_editions]="No Windows editions were found in: %s"
    [install_editions]="Available Windows editions:"
    [install_edition_prompt]="Which edition do you want to install? [1]: "
    [install_edition_selected]="Selected Windows edition: %s"
    [install_edition_invalid]="Invalid Windows edition: %s"
    [install_apply_mode_invalid]="Invalid WIM apply mode: %s (use auto, volume or directory)"
    [install_edition_label]="Edition: %s"
    [install_source_label]="Windows image: %s"
    [install_target_label]="Target partition: %s"
    [install_user_label]="Administrator: %s"
    [install_bcd_label]="Boot files (BCD): %s"
    [install_system_disk_refused]="Refusing to repartition the running system disk: %s"
    [install_target_mounted]="The Windows target partition %s is mounted at %s; unmount it first."
    [install_esp_reused]="Reusing the existing EFI mount %s at %s."
    [install_esp_readonly]="The EFI mount %s is read-only; remount it read-write first."
    [install_select_disk_prompt]="Select the target disk [1]: "
    [install_select_partition_prompt]="Select the Windows partition [1]: "
    [install_select_esp_prompt]="Select the EFI partition [1]: "
    [install_partition_wrong_disk]="Partition %s does not belong to disk %s."
    [install_target_not_ntfs]="Partition %s has filesystem %s; format it with --format-target first."
    [install_esp_not_fat]="EFI partition %s has filesystem %s; format it with --format-target first."
    [install_formatting_target]="Formatting the target partition %s as NTFS..."
    [install_formatting_esp]="Formatting the EFI partition %s as FAT32..."
    [install_ntfs_volume_unavailable]="wimlib was built without libntfs-3g; applying to a mounted directory instead (NTFS ACLs and junctions may be lost)."
    [install_applying]="Applying Windows image: %s"
    [install_apply_command]="Running wimlib apply command:"
    [install_target_mount_failed]="Could not mount the Windows partition %s read-write."
    [install_windows_dir_missing]="The applied image has no Windows directory at: %s"
    [install_mounting_esp]="Mounting the EFI system partition %s..."
    [install_bcd_running]="Rebuilding the Windows BCD store (removing stale Windows 10/11 entries)..."
    [install_bcd_command]="Running BCD command:"
    [install_bcd_missing]="BCD-SYS did not create EFI/Microsoft/Boot/BCD; the disk may not boot."
    [install_bcd_retry_with_esp]="BCD-SYS could not find the EFI partition automatically; retrying with the selected partition."
    [install_bcd_failed]="BCD-SYS failed to configure the Windows boot files."
    [install_boot_entry_dry_run]="A Windows Boot Manager UEFI entry would be created if none exists."
    [install_boot_entry_found]="Windows Boot Manager UEFI entry already registered: %s"
    [install_boot_entry_create]="Creating the Windows Boot Manager UEFI entry..."
    [install_boot_entry_created]="Created Windows Boot Manager UEFI entry %s."
    [install_boot_entry_failed]="Could not create the Windows Boot Manager UEFI entry: %s"
    [install_boot_order_failed]="The UEFI BootOrder could not be updated; use 'ved -b uefi' if needed."
    [install_bcd_skipped]="Boot file creation was skipped (--no-bcd)."
    [install_bcd_sys_missing]="BCD-SYS was not found or is not executable: %s"
    [install_bcd_extract_failed]="Could not download or extract the BCD-SYS AppImage."
    [install_http_missing]="curl or wget is required to download a Windows ISO or BCD-SYS."
    [install_downloading]="Downloading %s..."
    [install_download_failed]="Could not download: %s"
    [install_drying_download]="Dry run: would download %s"
    [install_cache_failed]="Could not create the download directory: %s"
    [install_unattend_failed]="Could not write the unattend.xml file in: %s"
    [install_password_prompt]="Password for the first Windows account (leave empty for no password): "
    [install_firstboot_failed]="Could not write the first-boot configuration script: %s"
    [install_account_password_invalid]="Invalid password for the first-boot script (remove quotes, percent, exclamation, |, &, <, >, ^, backslash and parentheses)"
    [install_target_reused]="Reusing the existing mount of %s at %s."
    [install_target_readonly]="The target is mounted read-only at %s; remount it read-write first."
    [install_account_user]="Administrator username [%s]: "
    [install_account_invalid]="Invalid Windows username: %s (use letters, digits, dot, dash or underscore; max 20 characters)"
    [install_account_sam_command]="Enabling and promoting %s in the offline SAM..."
    [install_account_sam_failed]="Could not update the offline SAM for user %s."
    [install_account_activated]="User %s is enabled and an administrator in the offline SAM."
    [install_sam_tools_missing]="chntpw and sampasswd (chntpw package) are required to edit the offline SAM."
    [install_reged_missing]="reged (from the chntpw package) is required to edit the offline Windows registry."
    [install_hive_missing]="Offline registry hives were not found in: %s"
    [install_config_select_partition]="Which existing Windows installation should be configured?"
    [install_config_select_partition_prompt]="Select the Windows partition [1]: "
    [install_config_account_prompt]="Enable an administrator and skip OOBE on this installed Windows? [Y/n]: "
    [install_config_user_required]="Pass --install-user NAME or answer the username prompt."
    [install_config_user_missing]="User %s is not in the offline SAM. A first-boot script will create it."
    [install_config_preparing]="Preparing the first-boot account for %s..."
    [install_config_staged]="First-boot script staged for %s. Reboot and sign in once to finish account creation."
    [install_config_skipped]="Offline Windows configuration skipped."
    [install_config_done]="Offline Windows configuration applied."
    [install_config_reboot_hint]="Shut down Windows cleanly and boot again to enter the desktop without OOBE."
    [install_config_hint]="After Windows has booted once, shut it down and run: ved -b install-config -p %s --install-user NAME"
    [install_reg_failed]="Could not write the offline registry keys: %s"
    [install_reg_command]="Writing OOBE bypass keys to the offline Windows registry..."
    [install_done]="Windows image applied to %s."
    [install_next_hint]="Boot the target computer in UEFI mode and select this disk to finish Windows setup."
    [install_stale_entry_hint]="If an old Windows Boot Manager entry boots into recovery, run: ved -b uefi --delete-windows-entries"
    [install_after_title]="Installation finished. What should happen next?"
    [install_after_reboot]="Reboot the machine now"
    [install_after_qemu]="Boot this disk with QEMU/KVM to finish Windows setup"
    [install_after_none]="Nothing (return to the shell)"
    [install_after_prompt]="Option [0]: "
    [install_reboot_confirm]="Reboot the machine now? The current session will be interrupted. [y/N]: "
    [install_qemu_starting]="Starting QEMU/KVM with the installed disk..."

    # Windows partition snapshots
    [snapshot_action_title]="What should be done with the Windows partition?"
    [snapshot_action_backup]="Create a snapshot (backup)"
    [snapshot_action_restore]="Restore a snapshot"
    [snapshot_action_list]="List stored snapshots"
    [snapshot_action_prompt]="Option [1]: "
    [snapshot_mode_title]="Which snapshot format should be used?"
    [snapshot_mode_files]="File archive (tar, overlay restore)"
    [snapshot_mode_raw]="Raw partition image (dd, full overwrite restore)"
    [snapshot_mode_prompt]="Option [1]: "
    [snapshot_partition_title]="Which Windows partition should be snapshotted?"
    [snapshot_partition_prompt]="Select the Windows partition [1]: "
    [snapshot_select_prompt]="Select the snapshot to restore [1]: "
    [snapshot_restore_target_title]="Where should the snapshot be restored?"
    [snapshot_restore_target_prompt]="Select the target Windows partition [1]: "
    [snapshot_format_target_prompt]="Format the target partition %s before restoring? This erases all its data. [y/N]: "
    [snapshot_formatting_target]="Formatting target partition %s..."
    [snapshot_format_failed]="Could not format the target partition %s."
    [snapshot_name_prompt]="Snapshot name (empty for automatic): "
    [snapshot_action_required]="Pass --snapshot-action backup|restore|list, or run interactively."
    [snapshot_action_invalid]="Invalid snapshot action: %s"
    [snapshot_mode_invalid]="Invalid snapshot mode: %s (use files or raw)"
    [snapshot_partition_required]="Pass --snapshot-partition DEV or --target-partition DEV."
    [snapshot_partition_invalid]="Snapshot partition is not a block device: %s"
    [snapshot_partition_mounted]="%s is mounted at %s. Unmount it before a raw snapshot."
    [snapshot_storage_failed]="Could not prepare the snapshot storage: %s"
    [snapshot_storage_conflict]="Snapshot storage is on %s itself; choose another --snapshot-storage DIR."
    [snapshot_name_required]="Pass --snapshot-name NAME or --restore NAME."
    [snapshot_not_found]="Snapshot not found: %s"
    [snapshot_archive_missing]="Snapshot file is missing: %s"
    [snapshot_list_title]="Snapshots stored in %s:"
    [snapshot_list_header]="  ID                              MODE   SIZE         CREATED"
    [snapshot_list_empty]="No snapshots found in %s."
    [snapshot_creating]="Creating snapshot %s (%s)..."
    [snapshot_estimate]="Estimated data: %s; available space: %s"
    [snapshot_space_insufficient]="Not enough space in %s: need %s, available %s"
    [snapshot_restore_estimate]="Data to restore: %s; free space on target: %s"
    [snapshot_restore_space_insufficient]="Not enough space on %s: need %s, available %s"
    [snapshot_raw_overwrite_notice]="Raw restore overwrites the whole partition; no separate format is needed."
    [snapshot_created]="Snapshot %s created: %s"
    [snapshot_backup_failed]="Could not write the snapshot file: %s"
    [snapshot_restore_prompt]="Restore snapshot %s to %s? This overwrites Windows data. [y/N]: "
    [snapshot_restore_cancelled]="Restore cancelled."
    [snapshot_restore_starting]="Restoring snapshot %s to %s..."
    [snapshot_restored]="Snapshot %s restored."
    [snapshot_restore_failed]="Could not restore the snapshot to %s."
    [snapshot_mode_mismatch]="Snapshot %s is not a %s snapshot."
    [snapshot_target_too_small]="Snapshot needs %s bytes but the target partition has %s bytes."
    [snapshot_action_label]="Snapshot action: %s"
    [snapshot_mode_label]="Snapshot mode: %s"
    [snapshot_target_label]="Windows partition: %s"
    [snapshot_name_label]="Snapshot: %s"
    [snapshot_storage_label]="Snapshot storage: %s"

    # Windows driver audit and local driver staging
    [drivers_action_title]="What should be done with the Windows drivers?"
    [drivers_action_scan]="Scan hardware and write a report"
    [drivers_action_install]="Stage local drivers for the next Windows boot"
    [drivers_action_list]="List saved driver reports"
    [drivers_action_download]="Download missing drivers from DriverDex and stage them"
    [drivers_action_search]="Search DriverDex without downloading"
    [drivers_action_prompt]="Option [1]: "
    [drivers_partition_title]="Which Windows partition should be audited?"
    [drivers_partition_prompt]="Select the Windows partition [1]: "
    [drivers_dir_prompt]="Directory with Windows driver INF files: "
    [drivers_action_required]="Pass --drivers-action scan|install|list|download, or run interactively."
    [drivers_action_invalid]="Invalid drivers action: %s"
    [drivers_partition_invalid]="Drivers partition is not a block device: %s"
    [drivers_dir_required]="--install-drivers requires --driver-dir DIR."
    [drivers_dir_invalid]="Driver directory not found: %s"
    [drivers_dir_conflict]="The driver directory %s is inside the Windows partition; use a copy outside it."
    [drivers_storage_failed]="Could not prepare the driver report storage: %s"
    [drivers_driverstore_missing]="No offline DriverStore found under %s; every device will be reported as missing."
    [drivers_list_title]="Driver reports stored in %s:"
    [drivers_list_header]="  REPORT                             SIZE         CREATED"
    [drivers_list_empty]="No driver reports found in %s."
    [drivers_scanning]="Scanning hardware and the offline Windows DriverStore on %s..."
    [drivers_report_title]="VED Windows driver report"
    [drivers_report_created_at]="Created: %s"
    [drivers_report_target]="Windows partition: %s"
    [drivers_report_system]="System: %s"
    [drivers_report_header]="  HARDWARE ID                             STATUS"
    [drivers_report_status_installed]="INSTALLED"
    [drivers_report_status_covered]="LOCAL DRIVER AVAILABLE"
    [drivers_report_status_missing]="MISSING"
    [drivers_report_summary]="Hardware IDs: %s; installed: %s; covered by local drivers: %s; missing: %s"
    [drivers_report_local_dir]="Local driver directory: %s"
    [drivers_report_created]="Driver report written to %s (%s missing of %s hardware IDs)."
    [drivers_install_starting]="Preparing local drivers from %s..."
    [drivers_install_prompt]="Stage %s matching driver package(s) from %s for the next Windows boot? [y/N]: "
    [drivers_install_cancelled]="Driver staging cancelled."
    [drivers_install_no_match]="No local INF file matches a missing hardware ID; nothing was staged."
    [drivers_install_copy_failed]="Could not copy drivers to %s."
    [drivers_install_script_failed]="Could not write the first-boot driver script: %s"
    [drivers_install_done]="Drivers staged in %s. The next Windows boot will run %s through pnputil."
    [drivers_reged_missing]="reged (package chntpw) is required to register the first-boot driver script."
    [drivers_hive_missing]="Windows SYSTEM registry hive not found in %s."
    [drivers_reg_failed]="Could not write the driver RunOnce registry file: %s"
    [drivers_action_label]="Drivers action: %s"
    [drivers_target_label]="Windows partition: %s"
    [drivers_dir_label]="Local driver directory: %s"
    [drivers_storage_label]="Driver report storage: %s"
    [drivers_download_prompt]="Download and stage drivers for %s hardware ID(s)? [y/N]: "
    [drivers_report_missing]="Driver report not found or unreadable: %s"
    [drivers_jq_missing]="jq is required to read DriverDex manifests."
    [drivers_sha256sum_missing]="sha256sum is required to verify DriverDex downloads."
    [drivers_http_missing]="curl or wget is required to download DriverDex data."
    [drivers_7z_missing]="7z (p7zip) is required to extract DriverDex packages."
    [drivers_driverdex_starting]="Looking for missing drivers for %s..."
    [drivers_driverdex_report_ids]="Missing hardware IDs in the report: %s"
    [drivers_driverdex_loading_index]="Loading the DriverDex index..."
    [drivers_driverdex_manifest_cached]="Manifest %s/%s cached: %s"
    [drivers_driverdex_manifest_download]="Downloading manifest %s/%s: %s"
    [drivers_driverdex_preparing_index]="Preparing the DriverDex catalog..."
    [drivers_driverdex_index_ready]="DriverDex catalog ready: %s drivers"
    [drivers_driverdex_indexing]="Indexing the DriverDex catalog..."
    [drivers_driverdex_searching]="Searching DriverDex for %s hardware IDs..."
    [drivers_driverdex_search_progress]="Search progress: %s/%s drivers, %s candidates"
    [drivers_driverdex_index_failed]="Could not download or read the DriverDex index or manifests."
    [drivers_driverdex_manifest_failed]="Could not load DriverDex manifest: %s"
    [drivers_driverdex_no_candidates]="DriverDex has no candidates for the missing hardware IDs."
    [drivers_driverdex_candidates_found]="Hardware IDs with DriverDex candidates: %s"
    [drivers_driverdex_trying]="Trying %s: %s (score %s)..."
    [drivers_driverdex_downloading]="Downloading and verifying driver packages..."
    [drivers_driverdex_part_cached]="Using verified cached part: %s"
    [drivers_driverdex_part_downloading]="Downloading: %s"
    [drivers_driverdex_part_ok]="Downloaded and verified: %s"
    [drivers_driverdex_part_bad_size]="Discarding part with unexpected size: %s != %s"
    [drivers_driverdex_part_bad_hash]="Discarding part with bad SHA-256: %s"
    [drivers_driverdex_extract_failed]="Could not extract driver package: %s"
    [drivers_driverdex_success]="Driver ready for %s: %s"
    [drivers_driverdex_summary]="%s driver package(s) prepared. Results: %s"
    [drivers_driverdex_results]="DriverDex results: %s"
    [drivers_driverdex_search_failed]="Could not search the DriverDex candidates."
    [drivers_driverdex_report_empty]="The report has no missing hardware IDs: %s"
    [drivers_driverdex_number_invalid]="Invalid --driverdex-%s value: %s"
    [drivers_driverdex_range_invalid]="Invalid DriverDex range: start %s, end %s"

    # UEFI boot entry manager
    [uefi_unavailable]="UEFI firmware is not available (/sys/firmware/efi is missing)."
    [uefi_efibootmgr_missing]="The efibootmgr command is required to manage UEFI boot entries."
    [uefi_list_failed]="Could not read the UEFI boot entries with efibootmgr."
    [uefi_no_entries]="No UEFI boot entries were found."
    [uefi_entries_title]="UEFI boot entries:"
    [uefi_active_legend]="The '*' marker means the entry is active."
    [uefi_windows_tag]="Windows"
    [uefi_entries_label]="UEFI entries to delete:"
    [uefi_windows_label]="Delete all Windows entries:"
    [uefi_actions_title]="What do you want to do?"
    [uefi_delete_one]="Delete one or more entries"
    [uefi_delete_windows]="Delete all detected Windows Boot Manager entries"
    [uefi_cancel]="Exit without changes"
    [uefi_action_prompt]="Option [0]: "
    [uefi_entry_prompt]="Entry number or BootXXXX (comma-separated, q to cancel): "
    [uefi_entry_invalid]="Invalid UEFI boot entry: %s"
    [uefi_entry_not_found]="UEFI boot entry not found: %s"
    [uefi_list_conflict]="--uefi-list cannot be combined with a delete option."
    [uefi_action_required]="Select an entry with --boot-entry, use --delete-windows-entries, --uefi-list, or run interactively."
    [uefi_nothing_selected]="No UEFI boot entries selected."
    [uefi_delete_summary]="The following UEFI boot entries will be deleted: %s"
    [uefi_delete_confirm]="Delete these UEFI boot entries? [y/N]: "
    [uefi_deleting]="Deleting UEFI boot entry %s..."
    [uefi_delete_failed]="Could not delete UEFI boot entry %s."
    [uefi_done]="UEFI boot entries deleted."
    [confirm_install]="WARNING: this overwrites the target partition. Continue? [y/N]: "
    [confirm_prepare]="WARNING: this ERASES the whole selected disk and creates new partitions. Continue? [y/N]: "
)
