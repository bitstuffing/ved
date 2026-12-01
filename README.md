# ved — Virtual External Devices

**Boot a physical disk, a partition or a disk image as a virtual machine, enter an installed Linux system as a chroot / container, download a Docker/OCI image and run it as a persistent chroot environment, open a PowerShell / cmd prompt on a Windows partition, or apply a Windows image to a partition of an external disk with `wimlib` — from one command.**

`ved` is a single, modular Bash tool that wraps QEMU/KVM, `chroot`, `systemd-nspawn`,
Docker/OCI image layers, `pwsh`/Wine and `wimlib` behind a friendly, interactive menu. It auto-detects your disks, EFI loaders, GPUs,
TPM and USB devices, installs missing OS packages for your distribution (PowerShell is a
deliberate exception), and asks for the administrator password only once.

---

## Table of contents

- [Features](#features)
- [Requirements](#requirements)
- [Supported distributions](#supported-distributions)
- [Installation](#installation)
- [Quick start](#quick-start)
- [Backends](#backends)
- [Docker images as chroot environments](#docker-images-as-chroot-environments)
  - [How it works](#how-it-works)
  - [Image storage and persistence](#image-storage-and-persistence)
  - [Image metadata and platform checks](#image-metadata-and-platform-checks)
  - [Security and limitations](#security-and-limitations)
- [PowerShell / cmd on a Windows partition (no VM)](#powershell--cmd-on-a-windows-partition-no-vm)
  - [Installing pwsh](#installing-pwsh)
  - [What the backend does](#what-the-backend-does)
  - [Verifying the PowerShell environment](#verifying-the-powershell-environment)
  - [Windows Update preparation terminal](#windows-update-preparation-terminal)
  - [Limitations — please read](#limitations--please-read)
- [Installing Windows from Linux with wimlib (no VM)](#installing-windows-from-linux-with-wimlib-no-vm)
  - [Interactive installation](#interactive-installation)
  - [Unattended installation](#unattended-installation)
  - [Installation flow](#installation-flow)
  - [Boot files and first boot](#boot-files-and-first-boot)
  - [Limitations](#limitations)
- [Windows partition snapshots](#windows-partition-snapshots)
- [Windows driver audit and local driver staging](#windows-driver-audit-and-local-driver-staging)
- [Managing UEFI boot entries](#managing-uefi-boot-entries)
- [Interactive flow](#interactive-flow)
- [USB devices (webcam, Bluetooth/AirPods, phones)](#usb-devices-webcam-bluetoothairpods-phones)
- [Display and OpenGL](#display-and-opengl)
- [TPM and Secure Boot](#tpm-and-secure-boot)
- [Languages](#languages)
- [Graphical desktop sessions (chroot / nspawn)](#graphical-desktop-sessions-chroot--nspawn)
- [nspawn status bar](#nspawn-status-bar-ctrla-prefix)
- [Options](#options)
- [Examples](#examples)
- [Project layout](#project-layout)
- [Development and testing](#development-and-testing)
  - [Reproducible container testing](#reproducible-container-testing)
  - [What the suite covers](#what-the-suite-covers)
  - [Adding a test](#adding-a-test)
  - [Manual smoke tests](#manual-smoke-tests)
- [Troubleshooting](#troubleshooting)
- [License](#license)

---

## Features

- **One entry point**: `./ved`. Run it with no arguments for an interactive menu.
- **Physical disks, partitions or images**: pass a whole disk (`--disk`), a Linux root
  partition (`--partition`) or a disk image (`--image`).
- **Six backends**: QEMU/KVM, `chroot`, `systemd-nspawn`, Docker/OCI image, a
  Windows shell backend that mounts an NTFS partition and opens **PowerShell 7 (`pwsh`)**,
  **cmd (via Wine)** or a **Windows Update preparation terminal** — with no QEMU process at all —
  and a Windows installation backend that applies an image with **`wimlib`** to a partition of an
  external disk, also without any QEMU/KVM process.
- **Docker images without Docker**: download Alpine, Debian, Ubuntu or any OCI image
  with `skopeo`, extract its layers into a plain directory and execute it with `chroot`.
- **Automatic detection** of disks, EFI system partitions, EFI loaders, guest OS,
  DRM render nodes, hardware TPM and USB devices.
- **OpenGL acceleration** through `virtio-vga-gl` and a selected DRM render node,
  with a safe fallback chain (`spice-gl` → `spice` → …).
- **TPM** via hardware passthrough or a software TPM (`swtpm`), and optional
  **Secure Boot** OVMF firmware.
- **USB auto-passthrough**: webcam and Bluetooth are passed automatically; Android
  phones are detected and offered. Includes a host-side Bluetooth reset trick so
  wireless earbuds (e.g. AirPods) work inside the VM.
- **Storage modes**: temporary (discard changes on exit) or persistent.
- **Automatic dependency installation** for your distribution, or `--no-install`.
- **Internationalization** with English and Spanish out of the box.
- **Dry run** (`--dry-run`) to print the exact command without running it.
- **Administrator password asked once**, then re-executes through `sudo` cleanly.
- **Graphical desktop sessions** in chroot/nspawn: launch a full desktop session
  (GNOME, KDE Plasma, Xfce, …) or a single app from an installed system, with GPU
  acceleration, Wayland/X11, audio and input devices.
- **GNOME 49+ aware**: ved inspects the installed system and, when GNOME no longer
  supports X11, starts the shell as a nested Wayland window instead of Xephyr.
- **nspawn status bar** (Ctrl+A prefix): when booting a full system with `--boot`,
  a persistent status bar shows machine name/PID and lets you Stop/Reboot/Poweroff/Quit
  without leaving the terminal.
- **Windows partition shell**: mounts the NTFS/BitLocker-unlocked partition read-only
  by default, maps it to a `C:` PSDrive in PowerShell (or `W:` in Wine cmd), and
  detects already-mounted partitions so it can reuse them. `--shell update` opens
  a networked pwsh terminal that downloads update packages and generates a DISM
  script to apply them after booting Windows/WinRE. `--auto` performs the whole
  check → download → boot Windows → install → reboot → status cycle without
  manual Windows steps. `--auto-vm` performs the same check/download/apply cycle
  inside QEMU/KVM with a copy-on-write overlay, so the Linux session and its
  UEFI boot order are never changed.
- **Windows installation without virtualization**: selects a target disk and partition from a menu,
  reads an ISO/WIM (local or downloaded), lists the Windows editions with `wiminfo`, applies the
  chosen image with `wimapply` and creates the UEFI boot files with BCD-SYS. No QEMU/KVM is involved.
- **Windows driver audit and DriverDex discovery**: compares host hardware IDs
  with the offline Windows DriverStore, writes a report, stages local INF
  packages, and can download verified missing packages from the public DriverDex
  index for installation on the next Windows boot. Downloads happen only when
  explicitly requested.
- **Windows Utils**: partition detection, mount handling, GPO staging and update
  helpers live in one shared module used by the shell backend and both automatic
  update modes. The PowerShell backend only launches shells and dispatches updates.
- **QEMU/KVM ignores unrelated host mounts**: a mounted Linux root, `/boot/efi` or
  another data partition on the same disk no longer blocks a Windows guest. Only
  a read-write host mount of the selected Windows/NTFS partition is rejected. If
  the EFI partition is already mounted, that mount is reused (read-only) instead
  of mounting the same filesystem twice.

## Requirements

- Linux with **Bash 4.3+**.
- **KVM** (`/dev/kvm`) for hardware acceleration — falls back to TCG (slow) if absent.
- A graphical session if you want a windowed VM (SPICE/GTK viewer) or a graphical
  chroot/nspawn/Docker session.

`ved` checks for its dependencies and can install them automatically. The logical
dependencies are:

| Purpose | Packages (logical) |
| --- | --- |
| Virtualization | `qemu-system-x86` / `qemu-full` / `qemu` |
| UEFI firmware | `OVMF` (`edk2-ovmf`, `ovmf`, …) |
| FAT tooling | `dosfstools` (`mkfs.vfat`) |
| Core tooling | `util-linux`, `coreutils`, `findutils` |
| SPICE viewer (optional) | `virt-viewer` (`remote-viewer`, `virt-viewer`, `spicy`) |
| Software TPM (optional) | `swtpm` |
| Containers (nspawn backend) | `systemd-container` |
| OCI image download (docker backend) | `skopeo` |
| Layer extraction (docker backend) | `tar` (and `zstd` for zstd-compressed layers when `tar` lacks `--zstd`) |
| OCI metadata (docker backend) | `sed`, `awk` (no interpreter needed) |
| Windows shell (powershell backend) | `pwsh` (PowerShell 7) — **not auto-installed**, see below; not needed for `--auto` |
| Windows installation (install backend) | `wimlib-imagex` / `wimapply` (`wimtools`, `wimlib-utils`, `wimlib`), `ntfs-3g`, `mkfs.ntfs`, `mkfs.vfat`, `efibootmgr` (to register the UEFI boot entry), `curl` or `wget` for downloads, `sgdisk` (optional, for `--prepare-disk`); BCD-SYS is downloaded automatically (or pass `--bcd-sys`) |
| Existing Windows configuration (install-config backend) | `ntfs-3g`, `chntpw` (`chntpw`, `reged`, `sampasswd`) to edit the offline SAM and hives |
| Windows snapshots (snapshot backend) | `ntfs-3g`, `tar`, `dd` (coreutils), `blockdev` (util-linux); `zstd` is optional for compressed archives/images |
| Windows driver audit and DriverDex (drivers backend) | `ntfs-3g`, `findutils`, and `reged` (from `chntpw`) for local staging; DriverDex downloads also need `jq`, `sha256sum`, `curl` or `wget`, and `7z` (`p7zip`); `iconv` (UTF-16 INF) and `lspci`/`lsusb` (fallback hardware scan) are optional |
| Automatic Windows Update (`--auto`) | `curl` or `wget`, `efibootmgr`, `systemctl`, `iconv`; a missing Windows Boot Manager entry is created from the selected disk's EFI partition |
| Automatic Windows Update in a VM (`--auto-vm`) | `curl` or `wget`, `qemu-img`/`qemu-nbd`, QEMU/KVM, OVMF, `mkfs.vfat` and `iconv`; **no** `efibootmgr` and no host reboot |
| NTFS access (powershell backend) | `ntfs-3g` (its `ntfs-3g.probe` gives the safest hibernation check) or kernel `ntfs3` support |
| Offline Windows users (manual console) | `chntpw` — lists and edits SAM users without booting Windows |
| cmd shell (optional) | `wine` |
| Nested X11 (optional) | `Xephyr` (only for guests that still support X11 sessions) |

`pwsh` must be installed manually. `ved` never tries to add a `powershell` package
automatically, because on Fedora/RHEL that name is either missing or not the
PowerShell 7 runtime. See [Installing pwsh](#installing-pwsh).

**Requirements inside the installed (guest) system** for a full graphical desktop:

| Guest desktop | What it needs |
| --- | --- |
| GNOME 49+ (Ubuntu 25.10+, Fedora 43+, …) | `mutter-devkit` (Ubuntu: package `mutter-dev-bin`) |
| GNOME ≤ 48, KDE Plasma, Xfce, MATE, Cinnamon, … | the usual session binary (`gnome-session`, `startplasma-x11`, `startxfce4`, …) |
| Any | `dbus-run-session` (package `dbus-daemon` / `dbus-x11`) |

## Supported distributions

Package names are resolved automatically for these families:

Debian/Ubuntu/Mint/Pop/Kali · Fedora/RHEL/CentOS/Nobara/Rocky/AlmaLinux ·
Arch/Manjaro/EndeavourOS/CachyOS · openSUSE/SLES · Alpine · Void.

If the package manager is unknown, use `--no-install` and provide the tools yourself.

## Installation

```bash
git clone https://github.com/bitstuffing/virtual-external-devices.git
cd virtual-external-devices
chmod +x ved
./ved
```

There is nothing to build. You can also symlink `ved` into your `PATH`:

```bash
sudo ln -s "$PWD/ved" /usr/local/bin/ved
```

## Quick start

Run it with no options — the interactive menu guides you through everything:

```bash
./ved
```

The tool will:

1. ask what you want to do (virtual machine, chroot, container, Docker/OCI image, Windows shell or install Windows on a partition);
2. for every backend except Docker/OCI, scan and list your physical disks and ask which one to use;
3. ask what to launch inside the system (Docker images do not offer full-system boot);
4. ask for the administrator password (once);
5. mount the system or extract the OCI layers, inspect it and detect the EFI loader, guest OS, desktop,
   memory, CPUs and storage mode;
6. show a summary of exactly what it is about to launch, and start it.

## Backends

| Backend | Flag | What it does |
| --- | --- | --- |
| **QEMU/KVM** | `-b qemu` | Runs a physical disk, a partition or an image as a full virtual machine (UEFI + SPICE). |
| **chroot** | `-b chroot` | Mounts an installed Linux system and enters it with `chroot`. Can bind the host display/audio with `--graphical`. |
| **systemd-nspawn** | `-b nspawn` | Mounts an installed Linux system and runs it as a container; `--boot` boots it with systemd. |
| **Docker/OCI image** | `-b docker` (aliases: `oci`, `docker-image`) | Downloads an OCI image with `skopeo`, extracts it to a directory and runs it with `chroot`. No Docker daemon, container runtime, namespaces or cgroups. |
| **Windows shell** | `-b powershell` (aliases: `pwsh`, `windows`) | Mounts a Windows partition and opens native PowerShell 7 (`--shell pwsh`), Wine cmd (`--shell cmd`) or the update preparation terminal (`--shell update`). `--auto` checks, downloads and installs updates across a reboot into Windows. `--auto-vm` temporarily uses QEMU/KVM instead, leaving Linux running. |
| **Windows installation** | `-b install` (aliases: `install-windows`, `windows-install`, `wininstall`, `wintogo`) | Applies a Windows ISO/WIM to a partition of a selected disk with `wimlib` and creates UEFI boot files with BCD-SYS. Runs entirely in the terminal; **no QEMU/KVM is started**. |
| **Existing Windows configuration** | `-b install-config` (aliases: `configure-install`, `config-install`, `windows-config`) | On an already installed Windows that has booted at least once, enables/promotes an existing SAM user and writes the OOBE-skip registry keys offline. |
| **Windows partition snapshots** | `-b snapshot` (aliases: `snap`, `windows-snapshot`, `backup`, `restore`) | Backs up an existing Windows partition as a file archive (`files`) or a raw byte-for-byte image (`raw`), with listing and confirmed restore. No QEMU/KVM is started. |
| **Windows drivers** | `-b drivers` (aliases: `windows-drivers`, `win-drivers`, `driver-audit`, `driver-scan`, `driverdex`) | Scans host hardware, compares it with the offline DriverStore, writes a report, stages local INF packages, and can download verified missing packages from DriverDex for the next Windows boot. No QEMU/KVM is started. |
| **UEFI boot entries** | `-b uefi` (aliases: `efi`, `efibootmgr`, `boot-manager`) | Lists UEFI boot entries and deletes stale ones with `efibootmgr`, including all detected Windows Boot Manager entries. |

For a Windows guest started directly with `-b qemu`, VED checks only the
Windows/NTFS partitions on the selected disk. A Linux root or EFI partition
mounted by the host is ignored; a Windows partition mounted read-write by the
host is still refused because QEMU would otherwise write to a live host mount.
`--auto-vm` never asks QEMU to own the physical disk: it boots a qcow2 overlay
instead, so the same rule applies to the overlay result rather than to every
partition on the disk.

> **Security:** `chroot` is not a security boundary. It runs with host privileges and exposes host kernel interfaces to the installed system. Use it only with installations you trust; use QEMU for untrusted disks or images. The same warning applies to the Docker backend: an OCI image is **not** sandboxed here.

## Docker images as chroot environments

The Docker backend treats a Docker/OCI image purely as a convenient distribution
format for a Linux root filesystem. It downloads the image with `skopeo` (no
Docker Engine) and then relies on VED's existing `chroot` infrastructure to
prepare `/dev`, `/proc`, `/sys`, `/run`, resolution, audio and the graphical
session. The image is executed directly on the host kernel.

```bash
./ved --backend docker --image alpine:latest
./ved --backend docker --image debian:stable
./ved --backend docker --image ubuntu:latest
./ved -b docker -i alpine:latest -c 'sh -c "cat /etc/os-release"'
./ved -b docker -i ubuntu:latest --graphical --session app --app xterm
```

The image is optional in an interactive terminal: `ved -b docker` prompts for
one and defaults to `alpine:latest`. Registry references can be prefixed with
`docker://` or `oci:`; Docker Hub and other `skopeo`-compatible registries work.

### How it works

1. `skopeo copy docker://<ref> dir:<cache>` downloads the manifest, configuration
   and layer blobs to persistent storage.
2. OCI layers are unpacked in order with `tar` into a plain rootfs directory.
   gzip, zstd and bzip2 layers are supported; `zstd` is used when installed
   `tar` does not support `--zstd`.
3. Whiteout files (`.wh.<name>` and `.wh..wh..opq`) are applied correctly, so
   deleted and hidden files from lower layers do not reappear. Unsafe absolute
   or `..` paths are rejected.
4. Image environment variables, `ENTRYPOINT`, `CMD` and `WorkingDir` are read
   from the OCI configuration. Host-controlled variables such as `DISPLAY`,
   `XAUTHORITY`, `DBUS_*` and `XDG_*` are never overridden by image metadata.
5. The resulting directory is passed to VED's normal chroot session flow, so
   `--graphical`, `--session`, `--app`, `--shell` and `--command` behave as they
   do for an installed Linux system.
6. For desktop sessions, VED creates the image user's home directory when the
   image does not contain one (common in LinuxServer/Webtop images), fixes its
   ownership and pre-creates the usual XDG directories.
7. When the guest itself starts a nested Wayland compositor (Xfce Wayland,
   labwc, GNOME devkit), VED exports the host Wayland socket under a distinct
   name (`ved-host-wayland-N`). The compositor can then connect to the host as
   a client while still creating its own `wayland-0` server socket without a
   name collision. VED also makes sure the guest can see the host's
   `/tmp/.X11-unix` sockets so its Xwayland selects a free display number
   instead of colliding with the host's `X0`.
8. Image `ENTRYPOINT`/`CMD` are only used as a fallback for single-app
   sessions. Interactive shells and VED's desktop sessions never inherit an
   init system such as s6 `/init`, which refuses to run outside PID 1.

An explicit `--command` always wins. Otherwise only single-app sessions fall
back to the image's `ENTRYPOINT` plus `CMD`; shell sessions start a shell and
desktop sessions use VED's own session picker.

### Image storage and persistence

By default images and rootfs directories live under
`${XDG_DATA_HOME:-~/.local/share}/ved/docker` (or `/root/.local/share/ved/docker`
when run as root). Override the location with `--docker-storage DIR`.

```bash
./ved -b docker --docker-storage /var/lib/ved/docker --image alpine:latest
./ved -b docker --docker-list
./ved -b docker --docker-prune
./ved -b docker --image alpine:latest --docker-reset
```

Cached images are reused automatically. Changes made inside the rootfs persist
between sessions; only `--docker-reset` rebuilds a rootfs from its image layers.
`--docker-prune` removes cached images that no longer have a saved rootfs.

### Image metadata and platform checks

`ved` compares the image's `architecture` and `os` fields with the host and
refuses incompatible images with a clear error. `--arch x86_64|aarch64` also
requests the matching platform from the registry when `skopeo` supports
`--override-arch`. Supported architectures are amd64/x86_64 and arm64/aarch64.

Image metadata is parsed entirely in the shell with small `sed`/`awk`
scanners, so no JSON library or interpreter is needed. `WORKDIR` is honoured
for both commands and interactive shells. Image `ENV` values are passed to the
guest, except for variables that would break VED's display, identity or D-Bus
integration.

### Security and limitations

- **chroot is not a security boundary.** There are no namespaces, cgroups,
  capabilities restrictions, seccomp or Docker daemon. Only use trusted images.
- OCI layers are extracted as root; malicious images can contain setuid files,
  device nodes or unusual ownership. VED rejects path traversal, but image
  content is otherwise trusted.
- Image entrypoints that rely on container-runtime behaviour (mount propagation,
  cgroups, `/dev/shm` sizing, service discovery, etc.) may need adjustment.
- `--session system`/`--boot` is not supported for Docker images; use the
  `chroot` or `nspawn` backend with an installed system instead.
- Docker images with non-Linux OS values are rejected.

## PowerShell / cmd on a Windows partition (no VM)

This backend answers a common question: *"can I use a Windows partition like a
chroot, just to get a `cmd` or PowerShell prompt without booting a whole VM?"*

**A literal Windows chroot is not possible.** `chroot` and `systemd-nspawn` share
the host's Linux kernel; Windows executables need the Windows NT kernel. There is
no way to run the partition's own `C:\Windows\System32\cmd.exe` or
`powershell.exe` on a Linux kernel. What `ved` can do instead is mount the
partition and run a **Windows-compatible shell around it**. Two modes are
available, and neither starts QEMU:

| Mode | Command | What it is | What you get |
| --- | --- | --- | --- |
| `pwsh` (default) | `pwsh -NoLogo -NoProfile -NoExit -File <ved-profile.ps1>` | Microsoft's **native Linux PowerShell 7** | A real PowerShell prompt. `ved` injects a small startup script that creates a `C:` PSDrive pointing at the mount and moves you there, so the prompt reads `PS C:\>`. |
| `cmd` | `wine cmd.exe` | **Wine's** `cmd.exe` reimplementation | A familiar `cmd` prompt. The Windows partition is exposed as `W:` (Wine keeps its own `C:` intact). Requires `wine`. |
| `update` | `pwsh -NoLogo -NoProfile -NoExit -File <ved-update-shell.ps1>` | **Native PowerShell 7** with helper commands | A terminal with network access that downloads MSU/CAB packages and writes a DISM script. It does **not** apply updates by itself — see [Windows Update preparation terminal](#windows-update-preparation-terminal). For a closed loop, use `--auto` instead. |
| `update` + `--update-manual` | `pwsh ... -File <ved-update-shell.ps1>` with Wine enabled | **Manual update/repair console** | Same update helpers, plus Windows `System32` tools invoked through Wine (`quser`, `qwinsta`, `net`, `tasklist`, `reg`, `systeminfo`, `dism`, `sfc`, `bcdedit`, `Invoke-VedWindowsTool`). Commands that collide with Linux (`net`, `whoami`, ...) are overridden to the Windows binary. Offline SAM users are listed/edited with `chntpw` (`Get-VedWindowsUsers`, `Invoke-VedChntpw`). Mounts the partition read-write by default. Run `Show-VedRepairHelp` inside the console. |

```bash
# PowerShell 7 on the detected Windows partition of a disk
./ved -b powershell -d /dev/nvme0n1

# Explicit partition; read-only is already the default
./ved -b powershell -p /dev/nvme0n1p3

# Allow writes (only when Windows is shut down cleanly, not hibernated)
./ved -b powershell -p /dev/nvme0n1p3 --windows-write

# Reassert read-only, e.g. after a config file enabled writes
./ved -b powershell -p /dev/nvme0n1p3 --windows-ro

# Map the partition to D: instead of C:
./ved -b powershell -p /dev/nvme0n1p3 --windows-drive D

# Wine cmd instead of PowerShell
./ved -b powershell -p /dev/nvme0n1p3 --shell cmd

# Windows Update preparation terminal (network + staging + DISM script)
./ved -b powershell -p /dev/nvme0n1p3 --shell update --windows-write

# Manual update/repair console (Windows tools via Wine, read-write)
./ved -b powershell -p /dev/nvme0n1p3 --update-manual

# Fully closed: check, download, install, reboot; -y skips the final prompt
./ved -b powershell -p /dev/nvme0n1p3 --auto -y

# One-shot command: ved dot-sources the C: mapping first, then runs your command
./ved -b powershell -p /dev/nvme0n1p3 -c 'Get-ChildItem C:\Windows | Select-Object -First 5'

# Inspect the mount and shell commands without running them
./ved -b powershell -p /dev/nvme0n1p3 --shell cmd --dry-run
```

### Installing pwsh

PowerShell 7 is not in most distributions' default repositories. `ved` will
never run `dnf install powershell` for you; install it once, then re-run `ved`.

Fedora / RHEL / Nobara:

```bash
curl -fsSL -O https://packages.microsoft.com/config/rhel/9/packages-microsoft-prod.rpm
sudo rpm -i packages-microsoft-prod.rpm
sudo dnf install -y powershell
pwsh --version
```

Debian / Ubuntu (adjust the version in the URL if needed):

```bash
wget -q https://packages.microsoft.com/config/debian/12/packages-microsoft-prod.deb
sudo dpkg -i packages-microsoft-prod.deb
sudo apt-get update
sudo apt-get install -y powershell
```

Arch: `yay -S powershell-bin`. For other distributions, see the
[official installation docs](https://learn.microsoft.com/powershell/scripting/install/installing-powershell-on-linux).
If you prefer not to install PowerShell, use `--shell cmd`; Wine comes from the
standard repositories.

### What the backend does

1. **Finds the partition.** If `--partition` is not given, it scans the selected
   disk for NTFS/BitLocker partitions and probes them read-only for
   `Windows\System32` to identify the actual system partition. If several look
   plausible, you are asked to choose.
2. **Mounts it safely.** The default is **read-only** (`-o ro,nosuid,nodev`).
   Use `--windows-write` for read-write. VED first asks `ntfs-3g.probe` whether a
   read-write mount is safe; if that tool is unavailable, it only treats a
   large `hiberfil.sys` with a real hibernation header as hibernated. The file's
   mere presence is not enough, so a cleanly shut down Windows installation with
   hibernation enabled is no longer falsely rejected. If the partition is already
   mounted by your desktop, `ved` reuses that mount point instead of mounting it
   twice.
3. **Creates private helper files.** The startup script is written to a
   user-owned `/tmp/ved-shell.XXXXXX` directory, not to the root-only
   `/run/ved` runtime directory. A private `PSReadLine_history.txt` is created
   there too. Your real PowerShell profile is never touched, and in command mode
   (`-c`) the startup script is dot-sourced before your command.
4. **Drops privileges correctly.** `pwsh` and Wine are started with `runuser`
   and a clean environment: `HOME`, `USER` and `LOGNAME` are re-read from
   `passwd`, `XDG_DATA_HOME`/`XDG_CONFIG_HOME` point to that home, and no root
   variables are inherited. In `cmd` mode the `WINEPREFIX` is derived from the
   same home.
5. **Cleans up.** The NTFS mount lives under `/tmp/ved-windows.XXXXXX`. The
   mount, helper scripts and history file are removed on exit; use `--keep-temp`
   if you want to inspect them.

### Verifying the PowerShell environment

If the prompt behaves strangely, run these two lines in the `PS C:\>` prompt:

```powershell
$env:HOME
(Get-PSReadLineOption).HistorySavePath
```

You should see your normal home (for example `/home/<user>`) and a path under
`/tmp/ved-shell.XXXXXX/PSReadLine_history.txt`. Seeing `/root` means an older
`ved` version or a wrapper changed the environment; re-run with `-v` and check
the `shell environment: user=... home=...` debug line.

### Windows Update preparation terminal

`--shell update` (aliases: `windows-update`, `winupdate`, `wu`) opens native
PowerShell 7 with the partition mapped as before, plus a set of helper commands.
It is explicit about what it can and cannot do:

- It **cannot** launch Windows Update against the offline partition.
  `UsoClient.exe`, `wuauclt.exe` and the Settings app are Windows
  executables/services; Wine does not implement the Windows servicing stack, and
  `pwsh` on Linux runs on the host kernel. Neither can update a Windows system
  that is not booted.
- It **can** use the network, read the offline Windows build from `ntoskrnl.exe`,
  open the Microsoft Update Catalog for a KB number, download MSU/CAB packages,
  and generate a `.cmd` script that applies them with DISM.

The helper commands available in the terminal are:

| Command | Purpose |
| --- | --- |
| `Show-VedUpdateHelp` | Print the built-in help again. |
| `Get-VedWindowsBuild` | Read the offline Windows version from the mounted partition. |
| `Get-VedCatalogUrl -KbNumber KB1234567` | Print the Microsoft Update Catalog search URL. |
| `Save-VedUpdatePackage -Url <https-url> [-Name <file.msu>]` | Download one package into the staging directory. |
| `Get-VedStagedUpdates` | List staged `.msu`/`.cab` files. |
| `Write-VedApplyScript [-Output <path.cmd>]` | Generate the DISM script. |

With `--windows-write`, packages and the generated script are staged in
`C:\VEDUpdates` on the Windows partition (adjust the drive letter with
`--windows-drive`). Without it, staging goes to a temporary directory and the
generated script asks you to set `VED_PACKAGE_DIR` when you run it.

Typical workflow:

```bash
./ved -b powershell -p /dev/nvme0n1p3 --shell update --windows-write
```

```powershell
Get-VedWindowsBuild
Get-VedCatalogUrl -KbNumber KB1234567
# Open the printed URL in a browser, copy the download link, then:
Save-VedUpdatePackage -Url 'https://catalog.s.download.windowsupdate.com/.../package.msu'
Get-VedStagedUpdates
Write-VedApplyScript
```

Then boot Windows (or WinRE), open an **administrator** command prompt and run
`C:\VEDUpdates\apply-ved-updates.cmd`. The script uses
`dism /Image:C:\ /Add-Package /PackagePath:...` and writes `ved-dism.log` next to
the packages. If WinRE assigns a different letter to the Windows partition, set
`VED_IMAGE_DRIVE` (for example `set VED_IMAGE_DRIVE=D:`) before running the
script. In this manual mode, downloading still requires a browser or a direct
HTTPS URL. The fully automatic mode below performs the catalog lookup and
download for you.

> This mode does **not** make Windows Update work under Linux. It is a staging
> helper for offline servicing. `--auto` still applies the update from a booted
> Windows session; no Windows servicing component is run on the Linux kernel.

### Fully automatic Windows Update (one command)

`--auto` is the closed-loop option for users who do not want to inspect logs,
copy catalog links or run commands in Windows. It uses no QEMU/KVM: Linux finds
and stages the packages, then Windows itself installs them after a reboot.

```bash
# Save all work first: this reboots the machine twice.
./ved -b powershell -p /dev/nvme0n1p3 --auto -y

# Restrict the catalog search to specific KB numbers (--kb implies --auto).
./ved -b powershell -p /dev/nvme0n1p3 --kb KB5132061 -y

# Show what would happen without downloading or rebooting.
./ved -b powershell -p /dev/nvme0n1p3 --auto --dry-run

# After the machine returns to Linux:
./ved -b powershell -p /dev/nvme0n1p3 --update-status
```

The automatic sequence is:

1. Read the offline build and architecture from `ntoskrnl.exe` and the installed
   `.mum` packages.
2. Search the Microsoft Update Catalog, choose the newest matching cumulative
   update (or the KB numbers passed with `--kb`), and download its MSU/CAB files
   into `C:\VEDUpdates` (adjust the drive letter with `--windows-drive`). This
   step is entirely in `lib/windows_update.sh`: Bash plus `curl`/`wget` and
   standard text tools, with no Python interpreter or third-party modules.
3. Refuse to continue if UEFI `BootNext` is already set. Save the original
   `BootOrder`, prepare a one-shot Linux service to restore it, and write a
   self-removing elevated Windows startup script.
4. Set a one-shot UEFI `BootNext` to Windows Boot Manager, unmount the Windows
   partition and reboot.
5. The Windows startup script applies the staged packages with
   `dism /Online /Add-Package /NoRestart`, writes
   `VEDUpdates\ved-update-status.txt`, removes its own startup entry and reboots.
6. Linux boots first again; the one-shot service restores the original boot
   order and removes itself. `--update-status` prints the result.

Without `-y`, `ved` asks for one confirmation after the packages have been
staged and before any boot setting is changed. With `-y`, the sequence is fully
unattended. The interactive Windows shell menu also offers the automatic mode as
option **4**.

Requirements and limits:

- **The machine will reboot.** Save work before starting. Keep the power on
  until Linux returns.
- UEFI with `efibootmgr` is required. VED adds `efibootmgr` to the auto-mode
  dependency list and can install it unless `--no-install` is used. A renamed
  boot entry is recognized through its `bootmgfw.efi` device path. If no Windows
  Boot Manager entry exists, VED creates one from the EFI partition of the
  selected disk (`\EFI\Microsoft\Boot\bootmgfw.efi`) and removes it again if the
  operation is rolled back. GRUB `grub-reboot` and BIOS/legacy systems are not
  supported. `systemctl` is used
  to schedule boot-order restoration; if it is unavailable, `ved` warns and you
  may need to restore `BootOrder` manually.
- Windows must be shut down cleanly (no hibernation/Fast Startup), BitLocker
  partitions must already be unlocked, and the partition must be writable.
  `--windows-ro` is rejected with `--auto`.
- Package discovery and staging are pure Bash using `curl` or `wget`; no Python,
  interpreter modules or JSON library are needed. Native `pwsh` is **not** needed
  for this mode either.
- The Windows installation must boot with `C:` as its system drive: the
  one-shot startup entry is installed under `C:\Windows\System32\GroupPolicy`.
- If Windows fails before the startup script runs, clear the one-shot boot
  target with `efibootmgr -N` and inspect `VEDUpdates\ved-update-status.txt` and
  `ved-auto-apply.log`. If the reboot command itself fails, `ved` clears
  `BootNext` and removes the prepared startup entry.

### Fully automatic Windows Update without rebooting Linux (`--auto-vm`)

`--auto-vm` is the no-reboot alternative. It stages the same packages on the
Windows partition, then boots **a private copy of the selected disk** in
QEMU/KVM. A qcow2 overlay uses the real disk as a read-only backing file, a
virtual ESP copied from that disk's EFI partition provides the Windows loader,
and temporary OVMF variables keep the guest firmware state separate. Neither
`BootNext`, `BootOrder`, nor host NVRAM is touched, and Linux stays in the same
terminal session.

```bash
# Update Windows in a VM; Linux is never rebooted.
./ved --auto-vm -y

# Restrict the catalog search to specific KB numbers (--kb implies auto mode).
./ved --auto-vm --kb KB5132061 -y

# Stage/plan only: print the commands without changing the disk or booting a VM.
./ved --auto-vm --dry-run

# Read the same result file afterwards.
./ved -b powershell -p /dev/nvme0n1p3 --update-status
```

The VM sequence is:

1. Reuse the Bash discovery/staging code from `--auto` to find the newest
   cumulative update (or the requested KBs) and download the MSU/CAB files to
   `C:\VEDUpdates`.
2. Write the self-removing elevated startup script and register it in local
   Group Policy using UTF-16LE `gpt.ini`/`scripts.ini` plus the Scripts CSE GUID.
   It **shuts the VM down** after DISM instead of rebooting.
3. Unmount Windows, create the qcow2 overlay and a temporary virtual ESP, then
   start QEMU/KVM with temporary OVMF variables.
4. The guest applies the packages with `dism /Online /Add-Package /NoRestart`,
   writes `VEDUpdates\ved-update-status.txt`, removes its startup entry and
   powers off the VM.
5. `ved` first mounts the overlay read-only through `qemu-nbd` and checks the
   guest status. Changes are copied back **only after a `SUCCESS` result**, and
   only for ranges that intersect the Windows partition. Every overwritten byte
   range is saved to a sparse backup first.
6. If QEMU fails, the status file is missing, the guest reports `FAILED`, or the
   overlay's NTFS is dirty, `ved` does not modify the real partition and removes
   the startup entry. Linux is never rebooted.

Without `-y`, `ved` asks for one explicit confirmation after discovery and
before the VM is started. Closing the SPICE viewer does not power off the VM in
this mode: `ved` keeps waiting for Windows to shut itself down, with a one-hour
timeout. The interactive Windows shell menu offers this mode as option **5**.
Native `pwsh` and `efibootmgr` are not needed.

Limits: the Windows partition must be writable, cleanly shut down and, if
BitLocker is used, already unlocked. Pass the real partition device of the
selected disk (not a decrypted mapper device) so changed blocks can be merged
at the correct disk offsets. The selected disk must not be in use by another VM
while the overlay is active. Changed clusters outside the Windows
partition (for example in the EFI partition) are intentionally discarded. Keep
the machine powered on until the merge finishes; the backup is removed when
`ved` exits.

### Limitations — please read

- This is **not** your installed Windows. Its own `System32\cmd.exe`,
  `powershell.exe`, drivers, services and registry are not used. `pwsh` is the
  cross-platform PowerShell 7 runtime, and `cmd` is Wine's implementation.
- Windows PowerShell **5.1** cannot run under Wine; use PowerShell 7 (`pwsh`) or
  Wine's `cmd` instead.
- **Windows Update cannot be run on the Linux kernel.** `--shell update` prepares
  packages and a DISM script. `--auto` stages the same packages and then lets a
  booted Windows session run DISM; see
  [Fully automatic Windows Update](#fully-automatic-windows-update-one-command).
- Read-only is the default on purpose. Most inspection and repair tasks work
  fine read-only; enable `--windows-write` only when you know the volume is not
  hibernated and you really want to change files. Linux NTFS mounts do not
  reproduce Windows ACL semantics exactly, so be careful with permissions.
- **BitLocker**: encrypted partitions must be unlocked first (for example with
  `dislocker`), then pass the unlocked device with `--partition`.
- `wine` cannot run as root. Start `ved` through `sudo` from your normal user
  account for `--shell cmd`. `pwsh` can run either as that user or directly as
  root.
- **`pwsh` is never installed automatically.** See
  [Installing pwsh](#installing-pwsh); if it is missing, `ved` prints the steps
  instead of letting a package transaction fail.

## Installing Windows from Linux with wimlib (no VM)

The `install` backend applies a Windows image directly to a partition on an
external disk. It is a terminal-only flow: **QEMU/KVM is neither installed nor
started for this backend**. The image is written with `wimlib`, and the UEFI boot
files are created by [BCD-SYS](https://github.com/jpz4085/BCD-SYS) (public GPLv3
AppImage, downloaded on demand).

> **Back up your data.** The selected partition is overwritten. `ved` refuses to
> write to a mounted target partition, but other mounted partitions on the same
> disk (for example a Linux `/boot`, `/home` or `/boot/efi`) are left untouched.
> Repartitioning the disk that hosts the running system is refused.

### Interactive installation

```bash
./ved
# Choose "Install Windows on a disk partition (wimlib, no VM)" (option 6)
# Later, after Windows has booted once: option 8, "Configure an existing
# Windows install (offline admin / OOBE)"
```

The menu asks, in order:

1. **Which disk** — all block devices are listed with size, model and bus type.
2. **Which partition** of that disk receives Windows. Choose `0` to create a
   fresh GPT layout (EFI 300 MB + MSR 16 MB + Windows) instead; this erases the
   whole disk and asks for an explicit confirmation (`-y` skips the prompt).
3. **Whether to format the target** — by default the selected NTFS partition is
   wiped and recreated, which avoids `wimlib` failing on leftover files from a
   previous Windows. The EFI partition is never formatted if it is already FAT32.
4. **Where the image comes from** — already downloaded ISOs in the cache are
   listed first, followed by a local ISO, a direct download URL, or a local
   `install.wim` / `install.esd`.
5. **Which edition** to apply (from `wiminfo` output).
6. A final **confirmation** before anything is written.

The EFI system partition is detected automatically from the selected disk; if
several qualify, you are asked which one should hold the boot files.

### Unattended installation

```bash
# Use a local ISO and an existing NTFS partition + EFI partition
sudo ./ved -b install -d /dev/sdb -p /dev/sdb3 --esp /dev/sdb1 \
  --iso ~/Downloads/Win11_24H2_English_x64.iso -y

# Download an ISO from a URL and pick an edition by name
sudo ./ved -b install -d /dev/sdb --target-partition /dev/sdb3 \
  --iso 'https://example.com/windows.iso' --edition 'Windows 11 Pro' -y

# Apply a standalone WIM, create a fresh GPT layout, skip boot files
sudo ./ved -b install -d /dev/sdb --wim ~/images/install.wim \
  --prepare-disk --no-bcd -y

# Print the exact commands without touching the disk
./ved -b install -d /dev/sdb -p /dev/sdb3 --iso ~/windows.iso --dry-run

# Boot the installed Windows once, shut it down, then apply the offline config
sudo ./ved -b install-config -p /dev/sdb3 --install-user bit -y
```

Downloaded ISOs and the BCD-SYS AppImage are cached in
`~/.local/share/ved/windows` (override with `--install-storage DIR`). On a later
run, `ved` lists the cached ISO in the source menu and selects it first (default;
`-y` accepts). If you choose a URL instead, it still asks whether to reuse the
cached file before downloading. The source URL is stored next to the file, so a
changed URL is reported. Interrupted downloads are resumed from the `.part` file.

### Installation flow

1. The ISO URL is downloaded with `curl`/`wget` (resumable) and cached, or a local
   ISO/WIM is used as-is.
2. An ISO is mounted read-only; `sources/install.wim` or `sources/install.esd` is
   located inside it.
3. `wimlib-imagex info` (aliases: `wiminfo`) lists the available editions.
4. `wimlib-imagex apply` (aliases: `wimapply`) writes the selected index to the
   target. When `wimlib` was built with `libntfs-3g`, it writes directly to the
   NTFS volume so ACLs and junctions are preserved. Otherwise the partition is
   mounted and the image is applied with `--no-acls --no-attributes`, which loses
   some Windows-specific metadata. Override the automatic choice with
   `--apply-mode volume|directory`.
5. A minimal `unattend.xml` is written to `Windows/Panther` to hide OOBE screens.
   User accounts and Setup-state registry keys are deliberately **not** applied
   at this stage: doing so before the first boot can make Windows enter recovery.
6. The EFI partition is mounted and BCD-SYS rebuilds
   `EFI/Microsoft/Boot/BCD` from its clean template and copies the Windows Boot
   Manager loader. Rebuilding (rather than merging) is what removes old
   `Windows 10`/`Windows 11` entries that would otherwise point at the previous
   installation.

### Boot files and first boot

- Boot files are created by default. Use `--no-bcd` only if you intend to install
  them yourself; the applied partition will otherwise not be bootable.
- BCD-SYS is called with `-c` (rebuild BCD) and without `-s` so it can also
  **register a `Windows Boot Manager` UEFI entry**. The clean rebuild removes
  stale `Windows 10`/`Windows 11` entries and the old device paths that cause the
  recovery-console loop; if the NVRAM entry is still missing, `ved` creates it
  with `efibootmgr` and puts it first in `BootOrder`.
- Pass `--bcd-sys /path/to/bcd-sys` to use a local copy instead of downloading the
  AppImage.
- The offline administrator and OOBE registry changes are a **separate backend**
  so they are only applied to an installation that has already booted once:
  ```bash
  sudo ./ved -b install-config -p /dev/nvme0n1p4 --install-user bit
  ```
  If the user already exists in the offline SAM, it is unlocked/enabled and
  promoted to the administrators group with `chntpw`. The OOBE skip keys
  (`BypassNRO`, `SkipMachineOOBE`, `AutoAdminLogon=0`, `setup.exe=3`,
  `SetupType=0`, `SystemSetupInProgress=0`) are then written into the offline
  `SOFTWARE`/`SYSTEM` hives with `reged`. Shut Windows down cleanly before
  running it; a read-only or hibernated volume is refused.
- If the username does not exist in the SAM, `install-config` stages
  `Windows/Setup/Scripts/ved-configure.cmd` instead of failing. The script is
  launched through `RunOnce` (and `SetupComplete.cmd` if Setup has not finished),
  creates the local account, adds it to the administrators group, and applies the
  same six registry values. No forced `shutdown` is executed; reboot or sign out
  manually to finish.
- With `-y`, pass `--install-user NAME` to `install-config`; the username prompt
  is skipped. `--install-password-file FILE` (or an interactive hidden prompt)
  supplies the password embedded in that first-boot script; leave it empty to
  create the account without a password.
- After the image is applied, the interactive menu asks what to do next:
  reboot the machine, boot the freshly installed disk with **QEMU/KVM** to finish
  Windows setup, or do nothing. With `-y` the prompt is skipped and you return to
  the shell. QEMU mode reuses the detected EFI partition and selects
  `EFI/Microsoft/Boot/bootmgfw.efi` automatically.
- If you choose to reboot instead, boot the target machine in **UEFI mode** and
  select the external disk. Windows setup and hardware drivers are completed on
  that machine.

### Limitations

- Windows installation media is **not redistributed** by `ved`: supply your own
  ISO/WIM or a direct download URL (for example an official Microsoft ISO).
- The target must be NTFS and the EFI partition FAT32. The interactive menu asks
  to format the target by default; use `--format-target` for the same behaviour
  in unattended runs. An already-FAT32 EFI partition is left untouched. Use
  `--prepare-disk` to repartition the whole disk (asks for confirmation).
- Only UEFI/GPT installations are supported; legacy BIOS/MBR boot is not created.
- A mounted Windows target partition is refused; unrelated mounted partitions on
  the same disk are fine. If the EFI partition is already mounted (e.g. at
  `/boot/efi`), that mount is reused; it must be writable.
- Repartitioning (`--prepare-disk`) the running system disk is refused.
- BCD-SYS and the Windows image run on the target hardware; out-of-box drivers
  for unusual hardware may need to be injected separately.

## Windows partition snapshots

The `snapshot` backend (interactive option 9) backs up and restores the selected
**Windows data partition**. It never starts QEMU/KVM. Two formats are available:

- `files` — a `tar` archive of the mounted NTFS filesystem. Pagefile, hibernation
  file, swapfile, `System Volume Information` and Recycle Bin are skipped.
  POSIX ACLs and extended attributes are intentionally **not** stored: NTFS/xattr
  combinations can return `E2BIG` warnings on driver-specific attributes, and a
  file-level restore cannot reproduce Windows security descriptors anyway.
  Use `raw` mode when exact metadata must be preserved. Restore is an overlay:
  files in the archive overwrite the target, but extra files already on the
  target are **not** deleted.
- `raw` — a byte-for-byte `dd` image of the partition. Restore overwrites the
  whole partition, so the target must be at least as large as the snapshot.

Before copying, `snapshot` prints the estimated data size and the free space in
the snapshot directory. Uncompressed backups are refused when there is not enough
space; a failed `tar`/`dd` always aborts the run with an explicit error and
removes the partial archive instead of leaving a partial snapshot marked as valid.

Snapshots are stored in `~/.local/share/ved/windows/snapshots` by default. Each
snapshot has a `.meta` file recording its name, mode, source partition, size and
compression. Use `--snapshot-storage DIR` to keep them elsewhere; the storage
directory must not be on the partition being snapshotted.

```bash
# Interactive: choose action, format, disk, partition and snapshot name
sudo ./ved -b snapshot

# File backup of an existing Windows partition
sudo ./ved -b snapshot --snapshot-action backup --snapshot-mode files \
  --target-partition /dev/nvme0n1p4 --snapshot-name before-update

# Raw image backup, compressed with zstd when available
sudo ./ved -b snapshot --snapshot-action backup --snapshot-mode raw \
  --target-partition /dev/nvme0n1p4 --snapshot-name before-update

# List and restore (the restore format comes from the snapshot metadata)
sudo ./ved --list-snapshots
sudo ./ved --restore before-update --target-partition /dev/nvme0n1p4

# Same restore with explicit confirmation disabled and no compression
sudo ./ved -b snapshot --restore before-update \
  --target-partition /dev/nvme0n1p4 --snapshot-no-compress -y

# Print the backup commands without executing them
sudo ./ved -b snapshot --snapshot-action backup --snapshot-mode raw \
  --target-partition /dev/nvme0n1p4 --dry-run
```

In interactive restore mode the workflow asks which snapshot to use, then asks
for the **target disk and partition again** (the restore destination can differ
from the disk chosen earlier). For `files` restores it then asks whether to
format the target before extracting; `-y` never auto-formats. Before extracting,
the free space on the target is compared with the snapshot size and the restore
is refused if it does not fit. `raw` restores overwrite the whole partition, so
no separate format is offered.

Shut Windows down cleanly before using `files` mode: Fast Startup / hibernation
is refused. For `raw` mode the partition must be **unmounted**. Restores ask for
confirmation unless `-y` is used, and a hibernated or read-only target is
refused for files restore. Only the Windows partition is included; the EFI
system partition is not part of the snapshot.

Aliases: `snap`, `windows-snapshot`, `backup` and `restore`. `--restore NAME`
and `--list-snapshots` automatically select this backend.

## Windows driver audit and local driver staging

The `drivers` backend (interactive option 10) audits a Windows installation
without starting QEMU/KVM. It reads hardware IDs from Linux sysfs (`pci`, `usb`,
`hid` and `acpi`), then parses every `*.inf` in
`Windows/System32/DriverStore/FileRepository` of the selected Windows partition.
If sysfs is unavailable, `lspci -nn` and `lsusb` are used as a fallback scan.
The report marks each hardware ID as installed, covered by a local driver, or
missing. Reports are stored in `~/.local/share/ved/windows/drivers` by default;
use `--drivers-storage DIR` to change the directory and `--list-driver-reports`
to list saved reports (this works without `sudo`). The audit mounts the Windows
partition read-only or reuses an existing mount.

> **Heuristic only.** Linux modalias IDs are compared with INF hardware IDs. This
> is useful for finding likely gaps before a Windows boot, but it is not an
> authoritative Device Manager report: INF matching is more complex than a text
> comparison. Driver versions, signed catalogs and WindowsUpdate-supplied
> drivers are not evaluated.

With `--driver-dir DIR`, local INF packages can be staged for the next Windows
boot. `ved` copies the whole directory to
`Windows\VED\Drivers\<timestamp>` on the Windows partition and adds an elevated
`SetupComplete.cmd` plus a `RunOnce` entry that runs
`pnputil /add-driver ... /install` for the matching INFs. No forced reboot is
issued. The target must be writable and cleanly shut down (Fast Startup and
BitLocker are checked by the shared Windows mounter). Staging is only performed
when explicitly requested; plain audits never write to Windows.

### DriverDex discovery and verified downloads

The `download` action (also available as `--driverdex` or the `driverdex`
backend alias) reads the newest audit report, or the file passed with
`--driverdex-report FILE`, and extracts the hardware IDs marked `MISSING` /
`FALTA`. It then loads the public DriverDex index and its active manifest
shards from `raw.githubusercontent.com/driverdex/driverdex/main/`, caching them
in `~/.cache/ved/driverdex` (override with `--driverdex-cache DIR`). The cache
is reused until `--driverdex-refresh` is requested. The index, each manifest,
the catalog build, the indexed hardware-ID search and every package download
print progress, so a long first run does not look stalled. The search indexes
target prefixes once instead of comparing every catalog entry with every device
ID.

Candidates are matched against both INF hardware IDs and compatible IDs. Exact
hardware-ID matches win over exact compatible-ID matches, followed by
more-specific hardware IDs, generic covering IDs and partial compatible IDs.
The first candidate that extracts successfully and contains an INF covering
the missing device is used; failed verification, extraction or INF matching
moves on to the next candidate. `--driverdex-max-candidates N` limits the
packages tried per device (`0` means all, default `10`).

Each package part is downloaded in `part_num` order, checked against its
SHA-256 and size (when supplied by the manifest), concatenated, and extracted
with `7z`. Packages are stored under `<drivers storage>/downloads` by default;
use `--driverdex-output DIR` to change that. The extracted INF tree is then
staged exactly like local drivers under `Windows\VED\Drivers\<timestamp>`, with
the same `SetupComplete.cmd` and `RunOnce` hook that runs
`pnputil /add-driver ... /install` on the next Windows boot. No forced reboot is
issued. `--driverdex-download-only` downloads and extracts packages without
mounting or writing to the Windows partition.

A DriverDex run writes `driverdex-results.txt` next to the audit reports.
Search-only runs never download packages or write to Windows. The one-based
`--driverdex-end` option works together with the zero-based `--driverdex-start`
option to process a slice of the missing hardware IDs, which is useful for
testing or resuming a long run manually.

Fresh-install behavior is unchanged: DriverDex is only consulted when the
`download` action is explicitly selected, and plain `scan` reports remain
read-only.

```bash
# Interactive: choose the action, partition and local driver directory
sudo ./ved -b drivers

# Scan hardware and write a report
sudo ./ved -b drivers --drivers-action scan \
  --target-partition /dev/nvme0n1p4

# Stage local drivers for the next Windows boot
sudo ./ved --install-drivers --driver-dir ~/Descargas/Drivers \
  --target-partition /dev/nvme0n1p4

# Search DriverDex without downloading packages or writing to Windows
sudo ./ved --search-drivers --target-partition /dev/nvme0n1p4

# Download verified packages and stage them for the next Windows boot
sudo ./ved --driverdex --target-partition /dev/nvme0n1p4

# Download and extract only (do not mount or write the Windows partition)
sudo ./ved --driverdex --driverdex-download-only \
  --target-partition /dev/nvme0n1p4

# Use a specific report and try at most five packages per device
sudo ./ved --driverdex \
  --driverdex-report ~/.local/share/ved/windows/drivers/20261201-120000-drivers.txt \
  --driverdex-max-candidates 5

# List reports without sudo
./ved --list-driver-reports
```

Aliases: `windows-drivers`, `win-drivers`, `driver-audit`, `driver-scan`,
`driverdex`, `windows-driverdex` and `download-drivers` (download action), plus
`search-drivers` (search-only action). `--install-drivers` and
`--list-driver-reports` automatically select this backend.

## Managing UEFI boot entries

The `install` backend normally replaces the old `Windows Boot Manager` NVRAM
entry automatically. If a stale entry still points at the reformatted disk and
the firmware drops you into the Windows recovery console, the `uefi` backend
lets you inspect and remove it without touching the files on disk:

```bash
sudo ./ved -b uefi                       # interactive: list, choose, delete
sudo ./ved -b uefi --uefi-list           # only inspect
sudo ./ved -b uefi --boot-entry 0002     # delete one entry (Boot0002 also works)
sudo ./ved -b uefi --delete-windows-entries -y
```

The interactive list marks detected Windows entries with `[Windows]` and shows
the EFI device path, so an entry can be recognized even if its label was
renamed. You can delete by the menu number or by `BootXXXX`, and several entries
may be given as a comma-separated list. Deletion always asks for confirmation
unless `-y` is used; `--dry-run` prints the `efibootmgr -b XXXX -B` commands
without executing them.

Aliases: `efi`, `efibootmgr`, `boot-manager`. This backend needs `efibootmgr`
and UEFI firmware (`/sys/firmware/efi`); it does not need a disk or partition
argument. Run it after the wimlib install and before the first boot into the new
Windows installation.

## Interactive flow

```
Available disks:
  1) /dev/nvme0n1  ...
Which disk do you want to use? [1]:

What do you want to do?
  1) Start it as a virtual machine (QEMU/KVM)
  2) Enter an installed Linux system (chroot)
  3) Run an installed Linux system as a container (systemd-nspawn)
  4) Open PowerShell or cmd on a Windows partition (no VM)
Option [1]:

Which Windows shell do you want?
  1) PowerShell 7 (native pwsh, no VM)
  2) cmd (Wine compatibility layer, no VM)
  3) Windows Update prep (pwsh with network, stage packages for offline apply)
Option [1]:

What do you want to launch inside the system?
  1) An interactive shell
  2) A single graphical application
  3) A full desktop session
  4) Boot the whole system (init/systemd)
Option [1]:

Where should the graphical session be shown?
  1) On the current desktop (host screen)
  2) In a separate nested window (Xephyr)
Option [1]:
```

The shell question only appears for the Windows backend; the session/GUI questions
only appear for chroot/nspawn. The last question is skipped automatically when the
installed desktop cannot run inside Xephyr (see [GNOME 49+](#gnome-49-and-newer)).

## USB devices (webcam, Bluetooth/AirPods, phones)

By default (`--usb-auto auto`) `ved` scans the USB bus and:

- **Webcams** (USB video class) are passed to the VM automatically.
- **Bluetooth adapters** are passed with `guest-reset=true,guest-resets-all=true`,
  and shortly after boot the host toggles the adapter's `authorized` flag `0 → 1`
  to recover it. This is what lets **wireless earbuds such as AirPods** work inside
  the guest.
- **Android phones** (known vendors or MTP interface) are detected and you are asked
  whether to pass them.

Control the behavior with:

| Option | Effect |
| --- | --- |
| `--usb-auto auto` | Pass webcam + Bluetooth, offer phones (default). |
| `--usb-auto all` | Also pass detected phones without asking. |
| `--usb-auto none` / `--no-usb` | Disable USB auto-detection. |
| `--usb VID:PID` | Pass a specific device (repeatable). |
| `--reset-bluetooth VID:PID` | Reset a device shortly after the VM starts (repeatable). |

The network is provided by an emulated `e1000e` NIC (`--network user`), which avoids
flaky vendor Wi-Fi/Bluetooth drivers inside the guest.

## Display and OpenGL

Display modes: `auto`, `spice-gl`, `spice`, `gtk-gl`, `gtk`, `sdl`, `vnc`, `none`.

In `auto` mode, `ved` prefers a GPU-accelerated SPICE/GTK window and falls back
gracefully if the viewer or render node is unavailable. Force options with
`--gl` / `--no-gl` and `--render-node /dev/dri/renderDXXX`. When OpenGL is active,
`ved` reports the render node in use.

## TPM and Secure Boot

- `--tpm` / `--no-tpm`: hardware TPM passthrough when `/dev/tpm0` or `/dev/tpmrm0`
  exists, otherwise a software TPM via `swtpm`.
- `--secure-boot`: selects the Secure Boot OVMF firmware.

## Languages

The interface ships in **English** and **Spanish**. Choose explicitly with
`--lang en` / `--lang es` (`-L`), otherwise it follows your locale. Adding a language
is a matter of copying `locale/en.sh` and translating the values.

## Graphical desktop sessions (chroot / nspawn)

With `--graphical` (or `--session desktop` in the menu) you can launch a **full
desktop environment** from an installed system:

```bash
# chroot backend (lightweight, no PID 1 isolation)
./ved --backend chroot --partition /dev/nvme0n1p2 --graphical --session desktop

# nspawn backend (container; no systemd user session unless --boot is used)
./ved --backend nspawn --partition /dev/nvme0n1p2 --graphical --session desktop
```

What gets bound automatically:

| Resource | chroot | nspawn |
| --- | --- | --- |
| X11 socket (`/tmp/.X11-unix`, read-write) | ✓ | ✓ |
| Wayland socket (exported into the private runtime dir) | ✓ | ✓ |
| GPU/DRM (`/dev/dri`, read-write) | ✓ | ✓ |
| Audio (`/dev/snd`, PipeWire/Pulse) | ✓ | ✓ |
| Input devices (`/dev/input`) | ✓ | ✓ |
| System D-Bus | ✓ (private guest bus) | ✓ (private bus for graphical sessions, host bus otherwise) |
| Session D-Bus | ✓ (`dbus-run-session`) | ✓ (`dbus-run-session`) |
| Private user runtime dir (`/run/user/$UID`) | ✓ | ✓ |
| Xauthority | ✓ | ✓ |

The guest gets its **own private `XDG_RUNTIME_DIR`**, owned by the graphical user.
Only the host sockets it actually needs are exported into it (the Wayland
compositor socket for the `host` target, plus the PulseAudio/PipeWire audio
sockets). The host's `/run/user/$UID` is never bind-mounted as a whole: sharing it
would make the guest's systemd, keyring, gvfs, Remmina and D-Bus daemons collide
with the host's live sockets.

The session is wrapped with `dbus-run-session` so GNOME/KDE can start their
required services (gvfs, keyring, etc.). `systemd-run --user` is used only when a
systemd *user* manager is actually running inside the container; a container
started without `--boot` has no PID 1 and therefore no user manager, so the host's
systemd socket must not be used.

For graphical `chroot` and `systemd-nspawn` sessions, `ved` also isolates the
session identity:

- it creates a UTS namespace with `unshare --uts` and sets the hostname from the
  guest's `/etc/hostname` (for example `bbm-Precision-5770`) before entering the
  chroot;
- it sets `XDG_SESSION_DESKTOP` and `XDG_CURRENT_DESKTOP` from the selected
  session's `DesktopNames` instead of copying the host's values. This is what
  lets applications such as MSEdge see the installed desktop rather than the
  host session;
- it starts the **guest's own** system D-Bus in a private `/run/dbus` instead of
  bind-mounting the host bus. Otherwise `hostnamectl` and D-Bus-aware
  applications would still report the host name even with an isolated UTS
  namespace;
- small `org.freedesktop.login1` and `org.gnome.DisplayManager` stubs are
  registered on that private bus. Neither a chroot nor a non-boot `nspawn`
  container has `systemd-logind` or GDM, so GNOME 49 otherwise fails while
  starting its system-actions state machine with `StartServiceByName ...
  login1`, then logs a GDM registration error;
- graphical sessions raise `RLIMIT_MEMLOCK` when the caller has
  `CAP_SYS_RESOURCE`. For `systemd-nspawn`, `ved` also passes
  `--rlimit=MEMLOCK=infinity`, which sets the limit directly on the container
  payload;
- the guest's `/etc/gcrypt/fips_enabled` force switch is masked with a read-only
  `/dev/null` bind during graphical sessions. libgcrypt otherwise refuses to use
  its unlocked secure-memory fallback in FIPS mode, and GNOME Keyring aborts with
  `out of core in secure memory` when `mlock()` cannot be satisfied. The guest's
  original file is restored when the session ends.

For `systemd-nspawn`, the private bus directory is also passed as
`--bind=...:/run/dbus`. nspawn mounts its own tmpfs on `/run` after the setup
mounts, so binding the directory only on the host root directory is not enough;
GNOME Shell would still report `Could not connect to system bus`.

If `unshare --uts` or the guest's `dbus-daemon` / `dbus-broker-launch` is
unavailable, `ved` warns and continues instead of refusing to start the desktop.

The system root is mounted **before** the graphical questions are asked, so `ved`
can inspect the installed desktop and offer only the options that will work.

**GUI target** (`--gui` / `--gui-target`):

- `host` (default): render on your current Wayland/X11 session. GPU acceleration is
  available.
- `nested`: start a nested Xephyr X server (isolated window). Xephyr has no DRI3,
  so the session is forced to software rendering (`LIBGL_ALWAYS_SOFTWARE=1`);
  GPU acceleration is only available with the `host` target. Only valid for
  desktops that still support X11 sessions.

The list of installed sessions is filtered by the selected target: Xephyr only
offers X11 sessions, a Wayland session needs a host compositor socket, and
GNOME ≥ 49 never offers its leftover `gnome-xorg.desktop` entry.

### GNOME 49 and newer

GNOME Shell 49 (for example Ubuntu 25.10) no longer supports X11 sessions. Running
`gnome-session` inside Xephyr starts the background services (Remmina, Evolution,
gvfs, …) but never starts the shell, which shows up as a permanent black screen.
Leftover `*-xorg.desktop` entries under `/usr/share/xsessions` do not change that.

When ved detects GNOME ≥ 49 in a `desktop` session it:

1. forces the `host` target (and skips the Xephyr question);
2. starts the shell directly as a nested Wayland window on your desktop:

   ```bash
   dbus-run-session -- gnome-shell --devkit --wayland --wayland-display ved-$$
   ```

3. warns if the guest has no `mutter-devkit` instead of leaving you with a black
   screen.

Trade-offs: this path does not go through `gnome-session`, so autostart
applications are not launched. That is usually desirable for a rescue/inspection
desktop. Passing your own command (`--command`) disables the automatic selection.

> **Status:** the chroot backend has been tested with Ubuntu 25.10 (GNOME 49)
> guests. The nspawn path uses the same command and the bindings listed above; it
> is considered experimental for GNOME 49+.

## nspawn status bar (Ctrl+A prefix)

When using `--backend nspawn --boot` (or selecting "Boot the whole system" in the
menu), a **persistent status bar** appears at the bottom of your terminal:

```
 Machine: ved-nvme0n1p2-12345  PID: 67890  Ctrl+A then: [S]top [R]eboot [P]oweroff [Q]uit ved
```

- **Normal typing** passes through to the container (no key conflicts)
- **Ctrl+A** enters *command mode* — the bar changes to show available actions
- In command mode: **S** = terminate, **R** = reboot, **P** = poweroff, **Q** = quit ved
- **Esc / Ctrl+C / Ctrl+A** cancels command mode

This works like tmux's prefix key or vi's command mode — accessible, no accidental
keypresses, and you never need another terminal to manage the container.

## Options

```
Common options:
  -b, --backend NAME    qemu, chroot, nspawn, docker, powershell, install, install-config, snapshot, drivers or uefi (default: qemu)
  -L, --lang CODE       Language code: en, es (default: from the environment)
  -d, --disk DEVICE     Physical disk, for example /dev/nvme0n1
  -i, --image REF       Disk image file (QEMU) or OCI image reference (Docker)
  -p, --partition DEV   Linux root partition (chroot/nspawn) or Windows partition
      --root-partition DEV
                        Alias for --partition
      --esp DEVICE      EFI system partition (auto-detected by default)
      --os TYPE         auto, linux or windows (default: auto)
      --efi-loader PATH EFI loader relative to the ESP (no `..`), or empty for the UEFI menu
      --storage MODE    temp or persistent (default: ask)
      --ram SIZE        Positive memory size, for example 8G or 8192M
      --cpus N          Number of virtual CPUs
      --accel MODE      auto, kvm or tcg (default: auto)
      --tpm             Enable TPM passthrough or a software TPM
      --no-tpm          Disable the TPM
      --secure-boot     Use the Secure Boot OVMF/AAVMF firmware
      --no-secure-boot  Disable Secure Boot
      --boot-menu       Show the QEMU boot menu (default)
      --no-boot-menu    Hide the QEMU boot menu
      --network MODE    user or none (default: user)
      --usb VID:PID     Pass a USB device to the VM; can be repeated
      --usb-auto MODE   auto, all or none (default: auto)
      --no-usb          Do not auto-detect USB devices
      --reset-bluetooth VID:PID
                        Reset a USB device shortly after the VM starts
      --display MODE    auto, spice-gl, spice, gtk-gl, gtk, sdl, vnc or none
      --gl              Force OpenGL acceleration
      --no-gl           Disable OpenGL acceleration
      --render-node DEV Force a DRM render node, for example /dev/dri/renderD128
      --user NAME       User to use inside a chroot, nspawn or Docker guest
  -c, --command CMD     Command to run in chroot, nspawn, Docker or powershell
      --shell NAME      powershell backend: pwsh, cmd or update (default: pwsh)
      --windows-write   Mount the Windows partition read-write (default: read-only)
      --update-manual   Interactive update/repair console with Windows tools
                        (implies --windows-write unless --windows-ro is set)
      --windows-ro      Force read-only (useful to override a config file)
      --windows-drive L Drive letter for the partition in pwsh (default: C)
      --auto            Fully automatic Windows Update; reboots into Windows
      --auto-vm         Fully automatic Windows Update in QEMU/KVM; Linux stays up
      --kb KB[,KB]      Restrict automatic discovery to specific KB(s) (implies --auto)
      --update-status   Print the last automatic Windows Update result
      --graphical       Bind the host display and audio into chroot/nspawn/Docker
      --boot            Boot the guest with systemd-nspawn instead of a command
      --session MODE    shell, app, desktop or system (default: ask)
      --app CMD         Run one graphical application (implies --session app)
      --gui TARGET      Host or nested Xephyr display: host or nested (default: ask)
      --gui-target TARGET
                        Alias for --gui
      --nested          Shortcut for --gui nested
      --host-display    Shortcut for --gui host
      --arch ARCH       QEMU guest / Docker image architecture: auto, x86_64 or aarch64
      --docker-storage DIR
                        Persistent OCI image and rootfs storage directory
      --docker-reset    Rebuild the Docker rootfs from its image layers
      --docker-list     List cached Docker/OCI images
      --docker-prune    Remove cached images that have no saved rootfs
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
      --format-target   Format the target partition (NTFS) and the ESP (FAT32)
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
      --uefi-list       Only list UEFI boot entries (uefi backend)

Other options:
      --config FILE     Load a configuration file before applying options (trusted Bash code)
      --no-install      Do not install missing packages
  -y, --yes             Answer yes to confirmation prompts
  -n, --dry-run         Print the command instead of running it
      --keep-temp       Keep temporary files after exit
  -v, --verbose         Show debugging output
  -h, --help            Show this help
  -V, --version         Show the version
```

> **Configuration security:** `--config` sources the file as Bash, including after
> privilege escalation. Only load configuration files you control and trust.

## Examples

```bash
# Interactive menu
./ved

# Boot a physical disk as a VM with 16 GB of RAM and 10 CPUs
./ved --disk /dev/nvme0n1 --ram 16G --cpus 10

# Boot a Windows disk with TPM and Secure Boot
./ved --disk /dev/nvme0n1 --os windows --tpm --secure-boot

# Boot a disk image, force software rendering
./ved --image ~/win11.qcow2 --no-gl

# Print the QEMU command without running it
./ved --disk /dev/nvme0n1 --dry-run

# Enter an installed Linux system with chroot, sharing the host display
./ved --backend chroot --partition /dev/nvme0n1p2 --graphical

# Launch a full desktop from an installed system (chroot).
# GNOME 49+ is detected automatically and started with gnome-shell --devkit.
./ved --backend chroot --partition /dev/nvme0n1p2 --graphical --session desktop

# Same with nspawn (experimental for GNOME 49+)
./ved --backend nspawn --partition /dev/nvme0n1p2 --graphical --session desktop

# Download an Alpine image and open an interactive shell in its persistent rootfs
./ved --backend docker --image alpine:latest

# Run a Debian image command, then reuse the extracted rootfs next time
./ved -b docker -i debian:stable -c 'cat /etc/debian_version'

# Graphical application from an Ubuntu OCI image
./ved -b docker -i ubuntu:latest --graphical --session app --app xterm

# Inspect cached images or reset an extracted rootfs
./ved -b docker --docker-list
./ved -b docker -i alpine:latest --docker-reset

# Apply a Windows ISO to an existing NTFS partition (no QEMU/KVM involved)
sudo ./ved -b install -d /dev/sdb --target-partition /dev/sdb3 \
  --iso ~/Downloads/windows.iso -y

# Download an ISO, create a fresh GPT layout and apply a specific edition
sudo ./ved -b install -d /dev/sdb --iso 'https://example.com/windows.iso' \
  --edition 'Windows 11 Pro' --prepare-disk -y

# Print the wimlib / BCD commands without changing the disk
./ved -b install -d /dev/sdb --target-partition /dev/sdb3 --iso ~/windows.iso --dry-run

# Boot the just-installed disk in QEMU without rebooting the host
sudo ./ved -b qemu -d /dev/sdb --os windows

# Inspect the exact command that would be used for a desktop session
./ved --backend chroot --partition /dev/nvme0n1p2 --graphical --session desktop --dry-run

# Boot a Linux install as a container with systemd (status bar with Ctrl+A)
./ved --backend nspawn --partition /dev/nvme0n1p2 --boot

# Run a single graphical app (e.g. Firefox) from an installed system
./ved --backend nspawn --partition /dev/nvme0n1p2 --graphical --session app --command firefox

# Force a specific desktop command instead of the automatic selection
./ved --backend chroot --partition /dev/nvme0n1p2 --graphical --session desktop \
  --command 'dbus-run-session -- gnome-shell --devkit --wayland --wayland-display ved-0'

# Pass a specific USB device and reset the Bluetooth adapter
./ved --disk /dev/nvme0n1 --usb 413c:301a --reset-bluetooth 8087:0033

# Open PowerShell 7 on a Windows partition (no QEMU VM)
./ved --backend powershell --disk /dev/nvme0n1

# Same, but with Wine cmd and an explicit partition
./ved -b powershell -p /dev/nvme0n1p3 --shell cmd

# Force read-only and use D: instead of C:
./ved -b powershell -p /dev/nvme0n1p3 --windows-ro --windows-drive D

# Run one PowerShell command against the Windows partition
./ved -b powershell -p /dev/nvme0n1p3 -c 'Get-ChildItem C:\'

# Stage Windows Update packages manually (the install itself needs booted Windows)
./ved -b powershell -p /dev/nvme0n1p3 --shell update --windows-write

# Or let ved check, download, install and reboot by itself
./ved -b powershell -p /dev/nvme0n1p3 --auto -y

# Do the same in QEMU/KVM without rebooting Linux
./ved -b powershell -p /dev/nvme0n1p3 --auto-vm -y

# Read the result after Linux comes back (or after the VM shuts down)
./ved -b powershell -p /dev/nvme0n1p3 --update-status
```

## Project layout

```
ved                     single entry point
lib/
  core.sh               globals, CLI parsing, privilege handling, dispatch
  i18n.sh               locale loading and message helpers
  platform.sh           distribution detection and dependency installation
  ui.sh                 menus, prompts, configuration summary
  disks.sh              disk/partition/EFI-loader/guest-OS detection
  firmware.sh           OVMF, TPM, audio, render nodes, USB detection
  display.sh            display mode selection and viewer launch
  session.sh            guest desktop probing and session setup
  windows_utils.sh      shared Windows partition/mount/GPO/update helpers
  windows_update.sh     offline build detection, catalog search and package staging (pure Bash)
  windows_update_vm.sh  QEMU/KVM update flow: overlay, virtual ESP, merge and rollback
  docker/
    registry.sh         skopeo download, image cache, storage helpers
    image.sh            OCI manifest/config metadata and platform checks
    rootfs.sh           layer extraction, whiteouts and persistent rootfs
  backends/
    qemu.sh             QEMU/KVM backend
    chroot.sh           chroot backend and shared chroot session helpers
    docker.sh           Docker/OCI image backend
    nspawn.sh           systemd-nspawn backend
    snapshot.sh         Windows partition backup/restore (tar files or raw dd image)
    powershell.sh       thin Windows shell backend (pwsh / Wine cmd / update dispatcher)
locale/
  en.sh                 English messages
  es.sh                 Spanish messages
tests/
  cli_test.sh           non-privileged CLI regression tests
.github/workflows/
  ci.yml                GitHub Actions validation workflow
```

## Development and testing

The automated checks are deliberately safe: they never mount devices, call
`sudo`, start QEMU, open `pwsh`/Wine, or touch installed systems. They run as a
normal user, use a private temporary directory, and stub external tools such as
`lsblk`, `have` and `t` where needed.

Run them from the repository root:

```bash
make syntax  # bash -n on ved, lib/*.sh, locale/*.sh
make test    # non-privileged CLI regression tests
make lint    # ShellCheck (skipped with a warning if not installed)
make check   # syntax + test + lint; this is the default target
make ci      # strict: format check + shellcheck required + all tests
make help    # list every available target
```

`tests/run.sh` is the underlying runner and adds developer conveniences:

```bash
tests/run.sh --list                 # list all case names
tests/run.sh --filter docker        # run only matching cases
tests/run.sh --filter docker --verbose   # trace into tests/last-run.log
tests/run.sh --keep-tmp             # keep the temporary test directory for inspection
tests/run.sh --no-lint --no-syntax  # tests only
```

Each check prints `ok - <name>`; a failure prints `not ok - <name>` and makes the
suite exit non-zero. GitHub Actions runs the strict suite on every push and pull
request (`.github/workflows/ci.yml`) on Ubuntu 24.04 and 22.04, installs
ShellCheck, checks formatting, uploads the traced test log as an artifact, and
also runs the same suite inside `Dockerfile.test`.

### Reproducible container testing

`Dockerfile.test` pins a Debian base with the exact tools the suite needs, so
local results match CI without installing anything on the host:

```bash
make test-container   # uses docker, or podman as a fallback
```

The container runs `tests/run.sh --ci`; no devices, mounts or `sudo` are needed.

### What the suite covers

- **CLI parsing and validation**: version/help, backend and shell aliases,
  invalid options, drive-letter validation, EFI loader traversal, RAM format.
- **Option normalization**: case-insensitive backends/shells, `--windows-write`
  and `--windows-ro` precedence, lowercase drive letters uppercased.
- **Locale loading**: English and Spanish contain the Windows backend keys, and
  missing keys fall back to the key name rather than crashing.
- **Runtime directories**: each run gets an isolated directory and cleanup
  removes it.
- **Windows backend helpers**:
  - mount options with and without a graphical user;
  - NTFS/BitLocker candidate detection and already-mounted partition reuse;
  - QEMU/KVM mount checks that ignore Linux mounts on the same disk but still
    reject a read-write host mount of the Windows partition;
  - safe hibernation detection via `ntfs-3g.probe` plus a strong `hiberfil.sys`
    header check, so the file's mere presence no longer blocks write access;
  - generated `C:` PSDrive script, private PSReadLine history path, and the
    absence of root-only `/run/ved` paths in generated scripts;
  - clean `runuser` environment for both `pwsh` and Wine: `HOME`, `USER`,
    `LOGNAME` and `XDG_*` come from `passwd`, never from root;
  - dry-run construction of the interactive, one-shot and `cmd` commands;
  - distribution-specific PowerShell install hints;
  - **Docker/OCI helpers**: skopeo blob naming, manifest/config parsing,
    layer digests, whiteout handling, symlink-traversal rejection, persistent
    rootfs, guest home creation, backend flow and ENTRYPOINT/CMD precedence;
  - **Graphical sessions**: desktop menu filtering for Docker, Wayland socket
    export naming, private Xwayland display numbers, private system bus,
    login1 stubs, memlock limits and libgcrypt FIPS masking;
  - **Repository integrity**: English/Spanish message-key parity and that
    every sourced module path actually exists.

### Adding a test

For a CLI-level check, add one line next to the other `run_ved` calls:

```bash
run_ved my_new_check 1 'Expected error text' --backend powershell --shell fish
```

For internal helpers, add a function that runs in a subshell, source only the
modules it needs, stub external commands, and return non-zero on failure. Register
it with `run_case` next to the other registrations:

```bash
run_case 'my new helper' run_my_helper
```

```bash
run_my_helper() (
    # shellcheck source=../lib/core.sh
    source "$PROJECT_ROOT/lib/core.sh"
    t() { printf '%s' "$1"; }
    local value
    value="$(my_helper)"
    [[ "$value" == "expected" ]]
)
```

Keep tests non-privileged. Put scratch files under `$TMPDIR_TEST` (removed by
the `EXIT` trap), and never hardcode a username, UID or real device path.

### Manual smoke tests

These need real hardware and are intentionally **not** part of `make test`:

```bash
# Print the exact mount and pwsh command without touching the partition
./ved -b powershell -d /dev/nvme0n1 --dry-run

# Open native PowerShell on the detected Windows partition (read-only)
./ved -b powershell -d /dev/nvme0n1

# Same with Wine cmd
./ved -b powershell -p /dev/nvme0n1p3 --shell cmd
```

In the resulting `PS C:\>` prompt, confirm the environment with
`$env:HOME` and `(Get-PSReadLineOption).HistorySavePath` as described in
[Verifying the PowerShell environment](#verifying-the-powershell-environment).

## Troubleshooting

- **"Hardware virtualization is not available"** — enable VT-x/AMD-V in your BIOS/UEFI
  (`/dev/kvm` must exist). Without it `ved` uses TCG, which is very slow.
- **No SPICE viewer found** — install `virt-viewer` (or use `spicy`), or use
  `--display none` for a headless run.
- **OpenGL context errors** — try `--no-gl`, or force a specific GPU with
  `--render-node /dev/dri/renderD128`.
- **Bluetooth disappears after the VM exits** — `ved` resets the adapter
  automatically; if it is still missing, re-run or pass `--reset-bluetooth VID:PID`.
- **Run `./ved --dry-run …`** to inspect the exact command and diagnose flags.
- **Black screen with a nested Xephyr window and GNOME 49+ (Ubuntu 25.10+)** —
  GNOME Shell 49 no longer supports X11, so `gnome-session` in Xephyr starts
  services but no shell. ved detects this and uses `gnome-shell --devkit` on the
  host display. The guest needs `mutter-devkit` (Ubuntu: `mutter-dev-bin`). Check
  the guest's GNOME version with `chroot <root> gnome-shell --version`.
- **`GNOME 49+ needs mutter-devkit in the guest`** — install the package that
  provides `/usr/libexec/mutter-devkit` in the installed system (Ubuntu:
  `mutter-dev-bin`; `dpkg -S /usr/libexec/mutter-devkit` tells you which one).
- **`Failed to start X Wayland: Directory "/tmp/.X11-unix" is not writable`**
  (nspawn) — the X11 socket directory must be bound read-write; the shell creates
  its own Xwayland socket there. ved binds it read-write.
- **`Created surfaceless renderer without GPU`** (nspawn) — `/dev/dri` was bound
  read-only or the container is not allowed to use the DRM devices. ved binds it
  read-write; if the GPU is still missing, bind the render node explicitly and
  allow it with `--property=DeviceAllow`.
- **`Couldn't connect to system bus` / `endSessionDialog.js` exception, then
  `could not connect to wayland server`** (nspawn) — the guest shell needs the
  system D-Bus (accounts service). Without `--boot` there is no system bus in the
  container, so ved binds the host's `/run/dbus`.
- **Mixed GNOME versions in the guest** (e.g. `gnome-shell 49~beta` with
  `mutter 49.0`) — happens on systems installed from a beta ISO and never fully
  upgraded. Run `apt full-upgrade` (or the equivalent) inside the installed system
  before reporting desktop problems.
- **GNOME/KDE falls back to "Something has gone wrong" screen** — ensure your user
  exists in the guest (UID 1000), use `--gui host`, or check `journalctl --user -f`
  inside the session for gnome-shell errors. For GNOME < 49, `--gui nested`
  (Xephyr) can help to isolate Wayland issues.
- **`Failed to connect to user scope bus via local transport: No data available`** —
  `systemd-run --user` was used in a container that was not booted with `--boot`.
  There is no systemd user manager inside it; `ved` falls back to
  `dbus-run-session`.
- **`DRI3 error` / `GL Helper exited with code 512` in Xephyr** — expected with a
  nested server. `ved` forces `LIBGL_ALWAYS_SOFTWARE=1` for the `nested` target.
  Use `--gui host` if you need GPU acceleration.
- **`ERROR: NVIDIA driver is not loaded`** — the guest ships NVIDIA userspace
  libraries but the NVIDIA devices are not available inside the chroot/container.
  Harmless; the session falls back to Mesa on the other GPU.
- **`couldn't connect to control socket ... /keyring/control` or
  `fuse: failed to access mountpoint .../gvfs`** — the guest was reusing the
  host's `/run/user/$UID`. `ved` creates a private runtime directory for the guest
  instead.
- **nspawn status bar not appearing** — requires a real TTY (`-t`); it won't show
  in scripts or pipes. Use `--dry-run` to verify the command.
- **`No NTFS or BitLocker partition was found`** (powershell backend) — pass the
  partition explicitly with `--partition`, or check that the device is really a
  Windows disk. BitLocker volumes must be unlocked first (for example with
  `dislocker`) and the unlocked mapper device passed with `--partition`.
- **`Neither ntfs-3g nor kernel ntfs3 support is available`** — install `ntfs-3g`.
- **`The Windows partition is hibernated`** — disable Windows Fast Startup
  (`powercfg /h off` in an elevated Windows prompt) before using
  `--windows-write`. The partition still works read-only. If Windows was shut
  down cleanly and you still see this message, install `ntfs-3g` so VED can use
  `ntfs-3g.probe` instead of relying on the `hiberfil.sys` header fallback.
- **`$MFTMirr does not match $MFT` / `NTFS is either inconsistent`** — the
  Windows filesystem is damaged, usually because a previous VM was powered off
  while DISM was still running. VED refuses to stage or merge changes until it
  is repaired. On Linux, first run `sudo ntfsfix /dev/nvmeXnYpZ` on the affected
  partition; `ntfsfix` repairs the `$MFTMirr` record, clears the dirty flag and
  empties the journal, which usually breaks the "Preparing automatic repair"
  loop. Then boot Windows, run `chkdsk C: /f /r` from an elevated prompt and
  reboot twice. If Windows still loops, use the installer's *Repair → Command
  Prompt*, assign a letter to the correct Windows partition with `diskpart`,
  verify with `dir <letter>:\VEDUpdates`, and run `chkdsk <letter>: /f /r`.
- **`QEMU/KVM and qemu-img are required for the virtual-machine Windows Update mode`**
  (`--auto-vm`) — install the QEMU system emulator, `qemu-img` and OVMF; see the
  dependency table. This mode deliberately does not use `efibootmgr`.
- **`Could not find the Windows boot loader in the EFI partition of the selected disk`**
  (`--auto-vm`) — the selected disk's ESP must contain
  `\EFI\Microsoft\Boot\bootmgfw.efi`. VED copies it into a temporary virtual
  ESP; it never writes to the host's firmware boot entries.
- **`The VM did not write a Windows Update result`** — with `--keep-temp`, VED
  copies `ved-update-status.txt`, `ved-startup-fired.txt`,
  `ved-auto-apply.log` and `ved-update-discovery.log` from the guest into
  `$VED_VM_DIR/guest-logs` before rollback. The marker distinguishes a Group
  Policy delivery failure (no marker) from a guest script failure (marker but
  no status). VED restores the original partition bytes and removes the one-shot
  startup entry before reporting failure.
- **`PowerShell 7 (pwsh) is not installed`** — see
  [Installing pwsh](#installing-pwsh). `ved` prints the same distro-specific
  steps and deliberately never auto-installs it. `--shell cmd` only needs
  `wine` from the standard repositories.
- **`The argument '.../ved-profile.ps1' is not recognized as the name of a script file`**
  — an older `ved` put the generated script in the root-only `/run/ved`
  directory. Current versions write it to a user-owned `/tmp/ved-shell.XXXXXX`
  directory; update `ved` if you still see this.
- **`Oops, something went wrong` / `System.IO.IOException: Permission denied`
  from PSReadLine** — check `$env:HOME` and
  `(Get-PSReadLineOption).HistorySavePath` in the prompt. They should show your
  normal home and a path under `/tmp/ved-shell.XXXXXX`. Current versions pass a
  clean environment to `runuser` and use a private history file. If you still
  see `/root`, run `ved -v` and include the `shell environment: user=... home=...`
  debug line when reporting it.
- **`Wine cannot run as root`** — run `ved` through `sudo` from your normal user
  account, or use `--shell pwsh`, which can also run directly as root.

## License

This project is released under the **GNU General Public License v3.0** (GPLv3).
See the full text at <https://www.gnu.org/licenses/gpl-3.0.html>.

You are free to use, study, share and improve it; derivative works must remain under
the same license, keeping these community freedoms for everyone.

---

Made by [@bitstuffing](https://github.com/bitstuffing) with love.
