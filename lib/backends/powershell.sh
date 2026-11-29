# Windows-partition shell backend: native PowerShell 7 (pwsh), or Wine cmd.
# This is deliberately NOT a VM: the NTFS partition is mounted and a Windows
# shell is started around it. It is a compatibility layer, not the installed
# Windows kernel (see the README for the exact limitations).

# Repeated here so standalone ShellCheck runs see the cross-file state.
: "${VED_UPDATE_VM:=0}"

PWSH_RUNNER=()
PWSH_RUNNER_HOME=""

# runuser does not reset HOME. Always resolve it from passwd at launch time and
# build a clean environment, so pwsh/Wine never inherit root's HOME.
powershell_user_home() {
    local user="$1" home

    [[ -n "$user" && "$user" != "root" ]] || return 1
    home="$(getent passwd "$user" 2>/dev/null | cut -d: -f6)"
    [[ -n "$home" && "$home" != "/" ]] || home="${VED_GUI_HOME:-}"
    [[ -n "$home" && "$home" != "/" ]] || return 1
    printf '%s' "$home"
}

powershell_gui_runner() {
    local user="$1" home runtime=""

    home="$(powershell_user_home "$user")" || return 1
    [[ -z "${VED_GUI_UID:-}" ]] || runtime="/run/user/$VED_GUI_UID"

    PWSH_RUNNER_HOME="$home"
    PWSH_RUNNER=(
        runuser -u "$user" -- env -i
        "HOME=$home"
        "USER=$user"
        "LOGNAME=$user"
        "SHELL=/bin/bash"
        "PATH=/usr/local/bin:/usr/bin:/bin"
        "TERM=${TERM:-xterm-256color}"
        "LANG=${LANG:-C.UTF-8}"
        "XDG_DATA_HOME=$home/.local/share"
        "XDG_CONFIG_HOME=$home/.config"
        "POWERSHELL_TELEMETRY_OPTOUT=1"
        "POWERSHELL_UPDATECHECK=Off"
    )
    [[ -z "$runtime" ]] || PWSH_RUNNER+=("XDG_RUNTIME_DIR=$runtime")

    debug "shell environment: user=$user home=$home"
}

powershell_binary() {
    if have pwsh; then
        printf 'pwsh'
    elif have powershell; then
        printf 'powershell'
    else
        return 1
    fi
}

powershell_fail_missing() {
    printf '%s %s\n' "$(t error_prefix)" "$(t powershell_missing)" >&2
    powershell_install_hint >&2
    exit 1
}

# Compatibility wrappers: the implementations now live in lib/windows_utils.sh.
powershell_existing_mountpoint() { windows_existing_mountpoint "$@"; }
powershell_is_hibernated() { windows_is_hibernated "$@"; }
powershell_volume_writable() { windows_volume_writable "$@"; }
powershell_mount_options() { windows_mount_options "$@"; }
powershell_mount_partition() { windows_mount_partition "$@"; }
powershell_plan_value() { windows_plan_value "$@"; }
powershell_gpo_encoding() { windows_gpo_encoding "$@"; }
powershell_gpo_decode() { windows_gpo_decode "$@"; }
powershell_gpo_encode() { windows_gpo_encode "$@"; }
powershell_gpo_work_file() { windows_gpo_work_file "$@"; }
powershell_show_update_status() { windows_show_update_status "$@"; }
powershell_windows_bootloader() { windows_esp_bootloader "$@"; }
powershell_partition_disk_number() { windows_partition_disk_number "$@"; }
powershell_remove_windows_startup() { windows_remove_startup "$@"; }
powershell_write_auto_apply() { windows_write_auto_apply "$@"; }
powershell_validate_auto_plan() { windows_validate_auto_plan "$@"; }

# Generated .ps1 files are launched as the graphical user (via runuser), so they
# must live in a directory that user can traverse. VED_RUN_DIR is root-only.
powershell_register_script() {
    local file="$1"

    cleanup_add_file "$file"
    if [[ -n "${VED_GUI_UID:-}" && "${VED_GUI_UID}" != "0" ]]; then
        chown "$VED_GUI_UID:${VED_GUI_GID:-$VED_GUI_UID}" "$file" 2>/dev/null || true
    fi
    chmod 600 "$file" 2>/dev/null || true
}

powershell_script_dir() {
    printf '%s' "${VED_WINDOWS_SCRIPT_DIR:-$VED_RUN_DIR}"
}

powershell_prepare_history() {
    local script_dir history_file

    script_dir="$(powershell_script_dir)"
    history_file="$script_dir/PSReadLine_history.txt"
    : >"$history_file" || return 1
    powershell_register_script "$history_file"
    printf '%s' "$history_file"
}

# Generates a small startup script that maps the mount to a drive letter and
# moves the prompt there. Kept separate from the user's real PowerShell profile.
powershell_write_profile() {
    local drive="$VED_WINDOWS_DRIVE"
    local root="$VED_WINDOWS_MOUNT"
    local script_dir
    local profile

    script_dir="$(powershell_script_dir)"
    profile="$script_dir/ved-profile.ps1"

    cat >"$profile" <<PS1
\$ErrorActionPreference = 'Continue'
\$vedHistory = '$script_dir/PSReadLine_history.txt'
try {
    if (Get-Command -Name Set-PSReadLineOption -ErrorAction SilentlyContinue) {
        Set-PSReadLineOption -HistorySavePath \$vedHistory -ErrorAction Stop
    }
} catch {
    # History is optional; never let it break the shell.
}
\$vedRoot = '$root'
if (-not (Test-Path -LiteralPath \$vedRoot)) {
    Write-Warning "Windows mount not found: \$vedRoot"
} else {
    if (-not (Get-PSDrive -Name '$drive' -ErrorAction SilentlyContinue)) {
        New-PSDrive -Name '$drive' -PSProvider FileSystem -Root \$vedRoot | Out-Null
    }
    Set-Location '${drive}:\'
}
function global:prompt { 'PS ${drive}:\> ' }
PS1

    powershell_register_script "$profile"
    printf '%s' "$profile"
}

# Update preparation terminal. This is native PowerShell 7 on Linux: it has
# network access, but it is NOT a booted Windows and cannot apply updates to the
# offline partition. It only downloads packages and generates a DISM script.
powershell_write_update_helper() {
    local script_dir helper

    script_dir="$(powershell_script_dir)"
    helper="$script_dir/ved-update.ps1"

    cat >"$helper" <<'PS1'
# Generated by ved. Do not edit; regenerate by starting the update shell again.
$ErrorActionPreference = 'Continue'

function Show-VedUpdateHelp {
    Write-Host @'
VED Windows Update preparation terminal
========================================

This is PowerShell 7 running on Linux. It has network access, but it cannot
apply updates to the offline Windows installation. Windows Update, USO and DISM
all need a booted Windows kernel and its servicing stack.

What works here:
  * Read the offline Windows build from the mounted partition.
  * Open the Microsoft Update Catalog for a KB number.
  * Download MSU/CAB packages into the staging directory.
  * Generate a .cmd file that applies staged packages with DISM.

What does NOT work here:
  * UsoClient.exe, wuauclt.exe or ms-settings:windowsupdate (no Windows services).
  * DISM /Image against the mounted partition (no Windows DISM on Linux).

Commands:
  Show-VedUpdateHelp                              This message
  Get-VedWindowsBuild                             Offline Windows version
  Get-VedCatalogUrl -KbNumber KB1234567           Catalog search URL
  Save-VedUpdatePackage -Url <https-url> [-Name <file.msu>]
                                                  Download one package
  Get-VedStagedUpdates                            List staged packages
  Write-VedApplyScript [-Output <path.cmd>]       Generate the DISM script

Afterwards boot Windows (or WinRE), open an administrator command prompt and
run the generated .cmd file. Review the DISM log that it writes. If WinRE
assigns a different letter to the Windows partition, set VED_IMAGE_DRIVE before
running the script (for example: set VED_IMAGE_DRIVE=D:).
'@
}

function Get-VedUpdateStageDir {
    $dir = $env:VED_UPDATE_STAGE_DIR
    if (-not $dir -or -not (Test-Path -LiteralPath $dir)) {
        throw "VED update staging directory is missing: $dir"
    }
    return $dir
}

function Get-VedWindowsBuild {
    $root = $env:VED_WINDOWS_MOUNT
    $kernel = Join-Path $root 'Windows/System32/ntoskrnl.exe'
    if (-not (Test-Path -LiteralPath $kernel)) {
        Write-Warning "Cannot read Windows/System32/ntoskrnl.exe from $root"
        return
    }
    try {
        $info = (Get-Item -LiteralPath $kernel).VersionInfo
        [pscustomobject]@{
            ProductVersion = $info.ProductVersion
            FileVersion    = $info.FileVersion
            FileBuildPart  = $info.FileBuildPart
        }
    } catch {
        Write-Warning "PE version information unavailable: $($_.Exception.Message)"
    }
}

function Get-VedCatalogUrl {
    param([Parameter(Mandatory = $true)][string]$KbNumber)
    if ($KbNumber -notmatch '^KB[0-9]{4,}$') {
        Write-Error "Expected a KB number such as KB1234567."
        return
    }
    "https://www.catalog.update.microsoft.com/Search.aspx?q=$KbNumber"
}

function Save-VedUpdatePackage {
    param(
        [Parameter(Mandatory = $true)][string]$Url,
        [string]$Name
    )
    if ($Url -notmatch '^https://') {
        Write-Error "Only https:// URLs are accepted."
        return
    }
    if (-not $Name) {
        $Name = [System.IO.Path]::GetFileName(([Uri]$Url).LocalPath)
    }
    $Name = [System.IO.Path]::GetFileName($Name)
    if ($Name -notmatch '\.(msu|cab)$') {
        Write-Error "The package name must end in .msu or .cab: $Name"
        return
    }
    $destination = Join-Path (Get-VedUpdateStageDir) $Name
    Write-Host "Downloading $Url"
    Invoke-WebRequest -Uri $Url -OutFile $destination
    Get-Item -LiteralPath $destination | Select-Object Name, Length, LastWriteTime
}

function Get-VedStagedUpdates {
    Get-ChildItem -LiteralPath (Get-VedUpdateStageDir) -File |
        Where-Object { $_.Extension -in '.msu', '.cab' } |
        Sort-Object Name
}

function Write-VedApplyScript {
    param([string]$Output)
    if (-not $Output) {
        $Output = $env:VED_UPDATE_APPLY_SCRIPT
    }
    if (-not $Output) {
        Write-Error "No output path was given and VED_UPDATE_APPLY_SCRIPT is not set."
        return
    }
    $drive = $env:VED_WINDOWS_DRIVE
    if (-not $drive) { $drive = 'C' }
    $windowsPath = $env:VED_UPDATE_WINDOWS_PATH
    $lines = [System.Collections.Generic.List[string]]::new()
    $lines.Add('@echo off')
    $lines.Add('setlocal')
    $lines.Add('rem Generated by ved. Run as administrator from Windows or WinRE.')
    $lines.Add('rem This applies the staged packages to the OFFLINE Windows image.')
    if ($windowsPath) {
        $lines.Add("set `"VEDPKGDIR=$windowsPath`"")
    } else {
        $lines.Add('if "%VED_PACKAGE_DIR%"=="" (')
        $lines.Add('  echo Set VED_PACKAGE_DIR to the folder containing the staged packages.')
        $lines.Add('  exit /b 1')
        $lines.Add(')')
        $lines.Add('set "VEDPKGDIR=%VED_PACKAGE_DIR%"')
    }
    $lines.Add('if not exist "%VEDPKGDIR%" (')
    $lines.Add('  echo Package folder not found: %VEDPKGDIR%')
    $lines.Add('  exit /b 1')
    $lines.Add(')')
    $lines.Add("set `"VEDIMGDRIVE=${drive}:`"")
    $lines.Add('if not "%VED_IMAGE_DRIVE%"=="" set "VEDIMGDRIVE=%VED_IMAGE_DRIVE%"')
    $lines.Add('set "VEDLOG=%VEDPKGDIR%\ved-dism.log"')
    $lines.Add('for %%P in ("%VEDPKGDIR%\*.msu" "%VEDPKGDIR%\*.cab") do (')
    $lines.Add('  echo Adding package: %%~nxP')
    $lines.Add('  dism /Image:%VEDIMGDRIVE%\ /Add-Package /PackagePath:"%%~fP" /LogPath:"%VEDLOG%"')
    $lines.Add('  if errorlevel 1 goto :failed')
    $lines.Add(')')
    $lines.Add('echo Done. Review %VEDLOG%')
    $lines.Add('exit /b 0')
    $lines.Add(':failed')
    $lines.Add('echo DISM failed. Review %VEDLOG%')
    $lines.Add('exit /b 1')
    $lines -join "`r`n" | Set-Content -LiteralPath $Output -Encoding ASCII
    Get-Item -LiteralPath $Output | Select-Object FullName, Length
}
PS1

    if [[ "${VED_UPDATE_MANUAL:-0}" -eq 1 ]]; then
        cat >>"$helper" <<'PS1'

# Manual repair tools. Commands that also exist on Linux (net, whoami, ...)
# are overridden here so they resolve to the Windows binary through Wine.
# Wine is a compatibility layer, not Windows: local SAM management and some
# servicing tools may still need a booted Windows/WinRE.
function Show-VedRepairHelp {
    Write-Host @'
CONSOLA MANUAL DE ACTUALIZACIÓN / REPARACIÓN
===========================================

PowerShell 7 se ejecuta en Linux. La partición Windows está montada; los .exe de
System32 se invocan con Wine (unidad W: del prefijo) y los comandos que colisionan
con Linux (net, whoami, ...) se redefinen aquí para apuntar a Windows.

Actualización / preparación:
  Show-VedUpdateHelp                              Ayuda de actualización
  Get-VedWindowsBuild                             Versión offline de Windows
  Get-VedCatalogUrl -KbNumber KB1234567           URL del catálogo
  Save-VedUpdatePackage -Url <https-url>          Descargar un paquete
  Get-VedStagedUpdates                            Paquetes descargados
  Write-VedApplyScript                            Generar script DISM offline

Usuarios (sin arrancar Windows):
  Get-VedWindowsUsers                             Listar usuarios del SAM (chntpw)
  Invoke-VedChntpw -u bit "$env:VED_WINDOWS_MOUNT/Windows/System32/config/SAM"
                                                  Editar usuario: desbloquear,
                                                  cambiar clave o promover a admin
  quser / qwinsta / query                         Sesiones (a través de Wine)

Comandos Windows vía Wine:
  net, tasklist, taskkill, reg, sc, schtasks, systeminfo, whoami_win
  dism, sfc, chkdsk, bcdedit, bootrec, bcdboot, reagentc, diskpart
  fsutil, icacls, takeown, attrib, cipher, driverquery, gpresult, gpupdate
  Invoke-VedWindowsTool -Name <exe> -ToolArgs <array>   Cualquier exe de System32

Ejemplos:
  quser
  net user
  net user bit /active:yes
  Get-VedWindowsUsers
  Invoke-VedChntpw -u bit "$env:VED_WINDOWS_MOUNT/Windows/System32/config/SAM"
  Invoke-VedWindowsTool -Name netstat -ToolArgs -an

LIMITACIÓN: Wine no gestiona la SAM local como Windows. `net user /active:` o
`net localgroup /add` pueden fallar aunque ya no den error de parámetros. Para
cambios fiables usa Invoke-VedChntpw, o arranca Windows (opción 5, QEMU/KVM)/
WinRE y ejecuta allí `net user`. DISM/SFC/bcdedit también pueden necesitar Windows
arrancado. Para aplicar paquetes offline usa Write-VedApplyScript y ejecútalo
desde Windows.
'@
}

function Get-VedWineExe {
    param([Parameter(Mandatory = $true)][string]$Name)
    $wineExe = "W:\Windows\System32\$Name.exe"
    if (Test-Path -LiteralPath $wineExe) { return $wineExe }
    $root = $env:VED_WINDOWS_MOUNT
    if ($root) {
        $localExe = Join-Path $root "Windows/System32/$Name.exe"
        if (Test-Path -LiteralPath $localExe) { return $localExe }
    }
    return $null
}

function Invoke-VedWindowsToolRaw {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [string[]]$ToolArgs = @(),
        [switch]$Quiet
    )
    if (-not (Get-Command wine -ErrorAction SilentlyContinue)) {
        Write-Warning 'Wine no está instalado; no se pueden ejecutar herramientas de Windows.'
        if ($Quiet) { return [pscustomobject]@{ Code = 1; Output = @() } }
        return 1
    }
    $prefix = Join-Path $env:HOME '.local/share/ved/wine'
    if (Test-Path -LiteralPath $prefix) {
        $env:WINEPREFIX = $prefix
        $env:WINEDEBUG = '-all'
        $env:WINEDLLOVERRIDES = 'mscoree,mshtml='
    }
    $exe = Get-VedWineExe -Name $Name
    if (-not $exe) {
        Write-Error "No se encontró $Name.exe en Windows/System32."
        if ($Quiet) { return [pscustomobject]@{ Code = 1; Output = @() } }
        return 1
    }
    $output = if ($ToolArgs) { & wine $exe @ToolArgs 2>&1 } else { & wine $exe 2>&1 }
    $code = $LASTEXITCODE
    $noise = 'ErrorPrintf|LoadString failed|GetResourceStringFromUtilDll|Tipo del recurso no encontrado'
    $clean = @($output | Where-Object { $_ -notmatch $noise })
    # -ToolArgs must receive the array as ONE argument. Using @ToolArgs here
    # would splat it into positional parameters ("bit", "/add", ...).
    if ($Quiet) {
        return [pscustomobject]@{ Code = $code; Output = $clean }
    }
    $clean | ForEach-Object { Write-Output $_ }
    return $code
}

function Invoke-VedWindowsTool {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(ValueFromRemainingArguments = $true)][string[]]$ToolArgs
    )
    $result = Invoke-VedWindowsToolRaw -Name $Name -ToolArgs $ToolArgs -Quiet
    $result.Output | ForEach-Object { Write-Output $_ }
    [void]$result.Code
}

function Get-VedWindowsUsers {
    $sam = Join-Path $env:VED_WINDOWS_MOUNT 'Windows/System32/config/SAM'
    if (-not (Test-Path -LiteralPath $sam)) {
        Write-Error "No se encontró el SAM offline en: $sam"
        return
    }
    if (-not (Get-Command chntpw -ErrorAction SilentlyContinue)) {
        Write-Warning 'chntpw no está instalado. Instálalo para listar/modificar usuarios offline.'
        return
    }
    & chntpw -l $sam
}

function Invoke-VedChntpw {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$ToolArgs)
    if (-not (Get-Command chntpw -ErrorAction SilentlyContinue)) {
        Write-Warning 'chntpw no está instalado. Instálalo para modificar la SAM offline.'
        return
    }
    & chntpw @ToolArgs
}

function quser {
    $result = Invoke-VedWindowsToolRaw -Name quser -ToolArgs $args -Quiet
    if ($result.Code -eq 0 -and $result.Output.Count -gt 0) {
        $result.Output | ForEach-Object { Write-Output $_ }
        return
    }
    $result = Invoke-VedWindowsToolRaw -Name qwinsta -ToolArgs $args -Quiet
    if ($result.Code -eq 0 -and $result.Output.Count -gt 0) {
        $result.Output | ForEach-Object { Write-Output $_ }
        return
    }
    if ($result.Output.Count -gt 0) {
        $result.Output | ForEach-Object { Write-Output $_ }
    }
    Write-Warning 'quser/qwinsta no funcionan bajo Wine en este equipo; usando la SAM offline.'
    Get-VedWindowsUsers
}
function qwinsta {
    $result = Invoke-VedWindowsToolRaw -Name qwinsta -ToolArgs $args -Quiet
    $result.Output | ForEach-Object { Write-Output $_ }
}
function query    { Invoke-VedWindowsTool -Name quser -ToolArgs $args }
function net {
    $result = Invoke-VedWindowsToolRaw -Name net -ToolArgs $args -Quiet
    $result.Output | ForEach-Object { Write-Output $_ }
    $text = ($result.Output -join "`n")
    if ($text -match 'net rap|Invalid command|Usage:') {
        Write-Warning 'El net.exe de Wine no gestiona la SAM local como Windows.'
        Write-Warning 'Para net user /active: o net localgroup /add, arranca Windows con la opción 5 o usa Invoke-VedChntpw.'
    }
}
function tasklist  { Invoke-VedWindowsTool -Name tasklist -ToolArgs $args }
function taskkill  { Invoke-VedWindowsTool -Name taskkill -ToolArgs $args }
function reg       { Invoke-VedWindowsTool -Name reg -ToolArgs $args }
function sc        { Invoke-VedWindowsTool -Name sc -ToolArgs $args }
function schtasks  { Invoke-VedWindowsTool -Name schtasks -ToolArgs $args }
function systeminfo { Invoke-VedWindowsTool -Name systeminfo -ToolArgs $args }
function dism      { Invoke-VedWindowsTool -Name dism -ToolArgs $args }
function sfc       { Invoke-VedWindowsTool -Name sfc -ToolArgs $args }
function chkdsk    { Invoke-VedWindowsTool -Name chkdsk -ToolArgs $args }
function bcdedit   { Invoke-VedWindowsTool -Name bcdedit -ToolArgs $args }
function bootrec   { Invoke-VedWindowsTool -Name bootrec -ToolArgs $args }
function bcdboot   { Invoke-VedWindowsTool -Name bcdboot -ToolArgs $args }
function reagentc  { Invoke-VedWindowsTool -Name reagentc -ToolArgs $args }
function diskpart  { Invoke-VedWindowsTool -Name diskpart -ToolArgs $args }
function fsutil    { Invoke-VedWindowsTool -Name fsutil -ToolArgs $args }
function icacls    { Invoke-VedWindowsTool -Name icacls -ToolArgs $args }
function takeown   { Invoke-VedWindowsTool -Name takeown -ToolArgs $args }
function attrib    { Invoke-VedWindowsTool -Name attrib -ToolArgs $args }
function cipher    { Invoke-VedWindowsTool -Name cipher -ToolArgs $args }
function driverquery { Invoke-VedWindowsTool -Name driverquery -ToolArgs $args }
function gpresult  { Invoke-VedWindowsTool -Name gpresult -ToolArgs $args }
function gpupdate  { Invoke-VedWindowsTool -Name gpupdate -ToolArgs $args }
function whoami_win { Invoke-VedWindowsTool -Name whoami -ToolArgs $args }
PS1
    fi

    powershell_register_script "$helper"
    printf '%s' "$helper"
}

powershell_run_pwsh() {
    local profile="$1" command="$2" script="" binary script_dir
    local -a pwsh_args=(-NoLogo -NoProfile)
    local -a runner=()

    script_dir="$(powershell_script_dir)"

    binary="$(powershell_binary)" || powershell_fail_missing

    if [[ -n "${VED_GUI_USER:-}" ]]; then
        powershell_gui_runner "$VED_GUI_USER" ||
            die "$(t shell_user_invalid "$VED_GUI_USER")"
        runner=("${PWSH_RUNNER[@]}")
    fi

    if [[ -n "$command" ]]; then
        script="$script_dir/ved-command.ps1"
        {
            printf ". '%s'\n" "$profile"
            printf '%s\n' "$command"
        } >"$script"
        powershell_register_script "$script"
        pwsh_args+=(-File "$script")
    else
        pwsh_args+=(-NoExit -File "$profile")
    fi

    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        info "$(t dry_run)"
        print_command "${runner[@]}" "$binary" "${pwsh_args[@]}"
        printf '\n'
        return 0
    fi

    info "$(t powershell_profile "$VED_WINDOWS_DRIVE")"
    if [[ -n "$command" ]]; then
        info "$(t powershell_command "$command")"
    else
        info "$(t powershell_shell)"
    fi

    "${runner[@]}" "$binary" "${pwsh_args[@]}"
}

powershell_run_update() {
    local profile="$1" helper="$2" command="$3" script="" binary script_dir proxy_var
    local prefix uid gid
    local -a pwsh_args=(-NoLogo -NoProfile)
    local -a runner=()

    script_dir="$(powershell_script_dir)"
    binary="$(powershell_binary)" || powershell_fail_missing

    if [[ -n "${VED_GUI_USER:-}" ]]; then
        powershell_gui_runner "$VED_GUI_USER" ||
            die "$(t shell_user_invalid "$VED_GUI_USER")"
        runner=("${PWSH_RUNNER[@]}")
    else
        runner=(env)
    fi

    # The generated helpers read their configuration from the environment, so
    # they work with both the clean runuser environment and a plain root shell.
    runner+=(
        "VED_WINDOWS_DRIVE=${VED_WINDOWS_DRIVE:-C}"
        "VED_WINDOWS_MOUNT=${VED_WINDOWS_MOUNT:-}"
        "VED_UPDATE_STAGE_DIR=${VED_UPDATE_STAGE_DIR:-}"
        "VED_UPDATE_WINDOWS_PATH=${VED_UPDATE_WINDOWS_PATH:-}"
        "VED_UPDATE_APPLY_SCRIPT=${VED_UPDATE_APPLY_SCRIPT:-}"
    )

    # Keep proxy settings: downloads from the catalog often need them.
    for proxy_var in HTTP_PROXY HTTPS_PROXY ALL_PROXY NO_PROXY \
                     http_proxy https_proxy all_proxy no_proxy; do
        [[ -z "${!proxy_var:-}" ]] || runner+=("$proxy_var=${!proxy_var}")
    done

    # The manual console runs Windows binaries through Wine. Prepare the same
    # prefix used by the cmd shell and expose the Windows partition as W:.
    if [[ "${VED_UPDATE_MANUAL:-0}" -eq 1 && -n "${VED_GUI_USER:-}" ]]; then
        uid="${VED_GUI_UID:-0}"
        gid="${VED_GUI_GID:-$uid}"
        prefix="$PWSH_RUNNER_HOME/.local/share/ved/wine"
        runner+=(
            "WINEPREFIX=$prefix"
            "WINEDEBUG=-all"
            "WINEDLLOVERRIDES=mscoree,mshtml="
        )
        install -d -m 700 -o "$uid" -g "${gid:-$uid}" "$prefix/dosdevices" ||
            die "$(t wine_prefix_failed)"
        timeout 90 "${runner[@]}" wineboot -u >/dev/null 2>&1 ||
            warn "$(t wine_prefix_failed)"
        ln -sfn "$VED_WINDOWS_MOUNT" "$prefix/dosdevices/w:" ||
            warn "$(t wine_prefix_failed)"
    fi

    script="$script_dir/ved-update-shell.ps1"
    {
        printf ". '%s'\n" "$profile"
        printf ". '%s'\n" "$helper"
        if [[ -n "$command" ]]; then
            printf '%s\n' "$command"
        elif [[ "${VED_UPDATE_MANUAL:-0}" -eq 1 ]]; then
            printf 'Show-VedRepairHelp\n'
        else
            printf 'Show-VedUpdateHelp\n'
        fi
    } >"$script"
    powershell_register_script "$script"

    if [[ -n "$command" ]]; then
        pwsh_args+=(-File "$script")
    else
        pwsh_args+=(-NoExit -File "$script")
    fi

    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        info "$(t dry_run)"
        print_command "${runner[@]}" "$binary" "${pwsh_args[@]}"
        printf '\n'
        return 0
    fi

    info "$(t powershell_profile "$VED_WINDOWS_DRIVE")"
    if [[ -n "$command" ]]; then
        info "$(t powershell_update_command "$command")"
    elif [[ "${VED_UPDATE_MANUAL:-0}" -eq 1 ]]; then
        info "$(t powershell_manual_shell)"
    else
        info "$(t powershell_update_shell)"
    fi

    "${runner[@]}" "$binary" "${pwsh_args[@]}"
}



powershell_windows_boot_entry() {
    local entries

    have efibootmgr || return 1

    # The verbose form includes the EFI device path, so a renamed or localized
    # boot entry is still recognized by bootmgfw.efi. Keep the plain form as a
    # fallback for older efibootmgr builds.
    entries="$(efibootmgr -v 2>/dev/null)" ||
        entries="$(efibootmgr 2>/dev/null)"

    printf '%s\n' "$entries" | awk '
        substr($0, 1, 4) != "Boot" { next }
        {
            id = substr($0, 5, 4)
            if (id !~ /^[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]$/) next
            marker = substr($0, 9, 1)
            if (marker != "*" && marker != " " && marker != "") next

            low = tolower($0)
            if (index(low, "windows boot manager") ||
                index(low, "\\efi\\microsoft\\boot\\bootmgfw.efi") ||
                index(low, "/efi/microsoft/boot/bootmgfw.efi") ||
                (index(low, "bootmgfw.efi") && index(low, "microsoft"))) {
                print id
                exit
            }
        }
    '
}



powershell_add_windows_boot_entry() {
    local loader part efi_path numbers disk num output id

    [[ -n "$VED_DISK" ]] || return 1
    loader="$(windows_esp_bootloader "$VED_DISK")" || return 1
    part="${loader%%|*}"
    efi_path="${loader#*|}"
    numbers="$(windows_partition_disk_number "$part")" || return 1
    read -r disk num <<<"$numbers"

    output="$(efibootmgr -c -d "$disk" -p "$num" \
        -L 'Windows Boot Manager (VED)' -l "$efi_path" 2>&1)" || {
        debug "efibootmgr -c failed: $output"
        return 1
    }
    id="$(printf '%s\n' "$output" |
        sed -n 's/^Boot\([0-9A-Fa-f]\{4\}\)\*.*/\1/p' | head -n1)"
    [[ -n "$id" ]] || return 1

    VED_CREATED_WIN_BOOT_ENTRY="$id"
    VED_CREATE_WIN_BOOT_ENTRY=1
    VED_UPDATE_BOOT_ENTRY="$id"
}

powershell_ensure_boot_entry() {
    local entry

    have efibootmgr || die "$(t windows_update_efibootmgr_missing)"
    [[ -n "$VED_UPDATE_BOOT_ENTRY" ]] && return 0

    entry="$(powershell_windows_boot_entry)" || entry=""
    if [[ -z "$entry" ]]; then
        if [[ "$VED_DRY_RUN" -eq 1 ]]; then
            info "$(t windows_update_boot_entry_dry_run)"
            VED_UPDATE_BOOT_ENTRY="XXXX"
            return 0
        fi
        info "$(t windows_update_creating_boot_entry)"
        powershell_add_windows_boot_entry ||
            die "$(t windows_update_boot_entry_create_failed)"
        entry="$VED_UPDATE_BOOT_ENTRY"
        info "$(t windows_update_boot_entry_created "$entry")"
    fi
    VED_UPDATE_BOOT_ENTRY="$entry"
}

powershell_boot_next_value() {
    efibootmgr 2>/dev/null |
        sed -n 's/^BootNext: *\([0-9A-Fa-f]\{4\}\).*/\1/p' |
        head -n1
}

powershell_remove_boot_restore() {
    local order_file="/etc/ved-update-boot-order"
    local helper="/usr/local/bin/ved-restore-boot-order"
    local unit="/etc/systemd/system/ved-update-restore-boot-order.service"
    local order=""

    if [[ -f "$order_file" ]]; then
        order="$(tr -d '\r\n' <"$order_file" 2>/dev/null || true)"
    fi

    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        print_command systemctl disable --now ved-update-restore-boot-order.service
        printf '\n'
        return 0
    fi

    if [[ "$order" =~ ^[0-9A-Fa-f,]+$ ]] && have efibootmgr; then
        efibootmgr -o "$order" >/dev/null 2>&1 || true
    fi
    if have systemctl; then
        systemctl disable --now ved-update-restore-boot-order.service >/dev/null 2>&1 || true
        systemctl daemon-reload >/dev/null 2>&1 || true
    fi
    rm -f "$order_file" "$unit" "$helper" || true
}


powershell_rollback_auto() {
    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        print_command efibootmgr -N
        printf '\n'
        windows_remove_startup
        powershell_remove_boot_restore
        return 0
    fi

    if have efibootmgr; then
        if [[ "$VED_CREATE_WIN_BOOT_ENTRY" -eq 1 &&
              -n "$VED_CREATED_WIN_BOOT_ENTRY" ]]; then
            efibootmgr -B -b "$VED_CREATED_WIN_BOOT_ENTRY" >/dev/null 2>&1 || true
            VED_CREATE_WIN_BOOT_ENTRY=0
            VED_CREATED_WIN_BOOT_ENTRY=""
        fi
        efibootmgr -N >/dev/null 2>&1 || true
    fi
    windows_remove_startup
    powershell_remove_boot_restore
}

powershell_prepare_boot_restore() {
    local boot_current boot_order entry remaining="" new_order
    local -a boot_entries=()
    local order_file="/etc/ved-update-boot-order"
    local helper="/usr/local/bin/ved-restore-boot-order"
    local unit="/etc/systemd/system/ved-update-restore-boot-order.service"

    boot_current="$(efibootmgr 2>/dev/null |
        sed -n 's/^BootCurrent: *\([0-9A-Fa-f]\{4\}\).*/\1/p' | head -n1)"
    boot_order="$(efibootmgr 2>/dev/null |
        sed -n 's/^BootOrder: *\([0-9A-Fa-f,]*\).*/\1/p' | head -n1)"

    if [[ -z "$boot_current" || -z "$boot_order" ]]; then
        warn "$(t windows_update_boot_restore_unavailable)"
        return 0
    fi

    IFS=',' read -r -a boot_entries <<<"$boot_order"
    for entry in "${boot_entries[@]}"; do
        [[ "$entry" =~ ^[0-9A-Fa-f]{4}$ ]] || {
            warn "$(t windows_update_boot_restore_unavailable)"
            return 0
        }
        [[ "$entry" == "$boot_current" ]] || remaining+=",$entry"
    done
    new_order="$boot_current$remaining"

    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        print_command printf '%s\n' "$boot_order"
        printf '\n'
        print_command efibootmgr -o "$new_order"
        printf '\n'
        print_command systemctl enable ved-update-restore-boot-order.service
        printf '\n'
        return 0
    fi

    if ! have systemctl; then
        warn "$(t windows_update_boot_restore_unavailable)"
        return 0
    fi

    printf '%s\n' "$boot_order" >"$order_file" || {
        powershell_rollback_auto
        die "$(t windows_update_boot_restore_failed)"
    }

    if ! cat >"$helper" <<'HELPER'
#!/usr/bin/env bash
set -Eeuo pipefail
order_file="/etc/ved-update-boot-order"
unit="/etc/systemd/system/ved-update-restore-boot-order.service"
[[ -f "$order_file" ]] || exit 0
order="$(tr -d '\r\n' <"$order_file")"
if [[ "$order" =~ ^[0-9A-Fa-f,]+$ ]] && command -v efibootmgr >/dev/null 2>&1; then
    efibootmgr -o "$order" >/dev/null 2>&1 || true
fi
rm -f "$order_file"
systemctl disable --now ved-update-restore-boot-order.service >/dev/null 2>&1 || true
rm -f "$unit" "$0"
systemctl daemon-reload >/dev/null 2>&1 || true
HELPER
    then
        powershell_rollback_auto
        die "$(t windows_update_boot_restore_failed)"
    fi
    chmod 755 "$helper" || {
        powershell_rollback_auto
        die "$(t windows_update_boot_restore_failed)"
    }

    if ! cat >"$unit" <<'UNIT'
[Unit]
Description=Restore UEFI boot order after VED automatic Windows Update
After=local-fs.target
ConditionPathExists=/etc/ved-update-boot-order

[Service]
Type=oneshot
ExecStart=/usr/local/bin/ved-restore-boot-order
RemainAfterExit=no

[Install]
WantedBy=multi-user.target
UNIT
    then
        powershell_rollback_auto
        die "$(t windows_update_boot_restore_failed)"
    fi

    systemctl daemon-reload >/dev/null 2>&1 || true
    systemctl enable ved-update-restore-boot-order.service >/dev/null 2>&1 || {
        powershell_rollback_auto
        die "$(t windows_update_boot_restore_failed)"
    }

    if [[ "$new_order" != "$boot_order" ]]; then
        efibootmgr -o "$new_order" >/dev/null || {
            powershell_rollback_auto
            die "$(t windows_update_boot_restore_failed)"
        }
    fi
    info "$(t windows_update_boot_restore_ready)"
}



powershell_update_auto() {
    local bash_helper plan_env discovery_log count kb candidate packages boot_entry boot_next
    local -a helper_args=()

    if ! have curl && ! have wget; then
        die "$(t windows_update_http_missing)"
    fi
    boot_next="$(powershell_boot_next_value)"
    [[ -z "$boot_next" ]] ||
        die "$(t windows_update_bootnext_busy "$boot_next")"

    bash_helper="$VED_ROOT/lib/windows_update.sh"
    plan_env="$VED_UPDATE_STAGE_DIR/ved-update-plan.env"
    discovery_log="$VED_UPDATE_STAGE_DIR/ved-update-discovery.log"

    helper_args=(
        --windows-root "$VED_WINDOWS_MOUNT"
        --stage-dir "$VED_UPDATE_STAGE_DIR"
    )
    [[ -z "$VED_UPDATE_KB" ]] || helper_args+=(--kb "$VED_UPDATE_KB")

    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        info "$(t windows_update_dry_run)"
        helper_args+=(--plan-only)
        print_command bash "$bash_helper" "${helper_args[@]}"
        printf '\n'
        powershell_ensure_boot_entry
        boot_entry="$VED_UPDATE_BOOT_ENTRY"
        powershell_prepare_boot_restore
        print_command efibootmgr -n "$boot_entry"
        printf '\n'
        print_command systemctl reboot
        printf '\n'
        return 0
    fi

    info "$(t windows_update_checking)"
    if ! bash "$bash_helper" "${helper_args[@]}" 2>&1 | tee "$discovery_log"; then
        die "$(t windows_update_discovery_failed)"
    fi
    [[ -f "$plan_env" ]] || die "$(t windows_update_discovery_failed)"

    count="$(windows_plan_value VED_UPDATE_PACKAGE_COUNT "$plan_env")"
    if [[ -z "$count" || "$count" == "0" ]]; then
        info "$(t windows_update_up_to_date)"
        return 0
    fi

    kb="$(windows_plan_value VED_UPDATE_KB "$plan_env")"
    candidate="$(windows_plan_value VED_UPDATE_CANDIDATE_VERSION "$plan_env")"
    packages="$(windows_plan_value VED_UPDATE_PACKAGE_NAMES "$plan_env")"
    windows_validate_auto_plan "$kb" "$candidate" "$packages"
    info "$(t windows_update_found "$kb" "$count")"
    info "$(t windows_update_auto_warning)"
    confirm_key windows_update_auto_confirm 0 || {
        info "$(t aborted)"
        return 0
    }

    windows_write_auto_apply "$kb" "$candidate" "$packages"
    info "$(t windows_update_apply_ready "$VED_UPDATE_APPLY_SCRIPT")"
    powershell_ensure_boot_entry
    boot_entry="$VED_UPDATE_BOOT_ENTRY"
    powershell_prepare_boot_restore
    info "$(t windows_update_boot_entry_found "$boot_entry")"
    info "$(t windows_update_setting_bootnext)"
    if ! efibootmgr -n "$boot_entry"; then
        powershell_rollback_auto
        die "$(t windows_update_bootnext_failed)"
    fi

    sync
    umount_path "$VED_WINDOWS_MOUNT"
    info "$(t windows_update_rebooting)"
    if have systemctl; then
        if ! systemctl reboot; then
            powershell_rollback_auto
            die "$(t windows_update_reboot_failed)"
        fi
    else
        if ! reboot; then
            powershell_rollback_auto
            die "$(t windows_update_reboot_failed)"
        fi
    fi
}

powershell_run_cmd() {
    local command="$1" prefix
    local uid="${VED_GUI_UID:-0}" gid="${VED_GUI_GID:-0}"
    local -a runner=()
    local -a wine_command=(wine cmd.exe)

    [[ -n "${VED_GUI_USER:-}" ]] || die "$(t wine_needs_user)"
    powershell_gui_runner "$VED_GUI_USER" ||
        die "$(t shell_user_invalid "$VED_GUI_USER")"
    prefix="$PWSH_RUNNER_HOME/.local/share/ved/wine"

    runner=("${PWSH_RUNNER[@]}")
    runner+=(
        "WINEPREFIX=$prefix"
        "WINEDEBUG=-all"
        "WINEDLLOVERRIDES=mscoree,mshtml="
    )

    if [[ -n "$command" ]]; then
        wine_command+=(/c "$command")
    fi

    if [[ "$VED_DRY_RUN" -eq 1 ]]; then
        info "$(t dry_run)"
        print_command "${runner[@]}" wineboot -u
        printf '\n'
        print_command "${runner[@]}" "${wine_command[@]}"
        printf '\n'
        return 0
    fi

    install -d -m 700 -o "$uid" -g "${gid:-$uid}" "$prefix" ||
        die "$(t wine_prefix_failed)"
    timeout 90 "${runner[@]}" wineboot -u >/dev/null 2>&1 ||
        warn "$(t wine_prefix_failed)"

    # Wine's own C: stays intact; the Windows partition is exposed as W:.
    ln -sfn "$VED_WINDOWS_MOUNT" "$prefix/dosdevices/w:" ||
        die "$(t wine_prefix_failed)"

    if [[ -n "$command" ]]; then
        info "$(t cmd_command "$command")"
    else
        info "$(t cmd_shell)"
    fi

    "${runner[@]}" "${wine_command[@]}"
}

backend_powershell() {
    local profile command="${VED_COMMAND:-}" mount_dir script_dir dir resolved_home helper="" staged

    detect_graphical_user_optional

    if [[ -n "${VED_GUI_USER:-}" ]]; then
        resolved_home="$(powershell_user_home "$VED_GUI_USER")" ||
            die "$(t shell_user_invalid "$VED_GUI_USER")"
        VED_GUI_HOME="$resolved_home"
    fi

    # Native pwsh is only needed for the interactive shells. The fully closed
    # automatic mode uses bash + curl/wget on Linux and Windows PowerShell
    # after boot.
    if [[ "$VED_SHELL" == "pwsh" ||
          ( "$VED_SHELL" == "update" && "$VED_UPDATE_AUTO" -eq 0 &&
            "$VED_UPDATE_SHOW_STATUS" -eq 0 ) ]]; then
        powershell_binary >/dev/null 2>&1 || powershell_fail_missing
    fi

    if [[ -n "$VED_ROOT_PARTITION" ]]; then
        [[ -b "$VED_ROOT_PARTITION" ]] ||
            die "$(t partition_missing "$VED_ROOT_PARTITION")"
    else
        select_disk
        detect_windows_partition
    fi

    if [[ "$VED_WINDOWS_WRITE" -eq 1 ]]; then
        warn "$(t windows_writable_warning)"
    fi

    show_configuration

    # Check UEFI prerequisites before touching the Windows filesystem. A missing
    # efibootmgr package cannot be fixed by staging packages. The boot entry is
    # only created after the update has been found and confirmed.
    if [[ "$VED_UPDATE_AUTO" -eq 1 && "$VED_UPDATE_VM" -eq 0 ]]; then
        have efibootmgr || die "$(t windows_update_efibootmgr_missing)"
    fi

    # The private run directory is root-only. Put both the mount and the
    # generated .ps1 files somewhere the unprivileged shell user can traverse.
    # The script directory must be separate from the mountpoint: mounting on
    # top of it would hide anything written there before the mount.
    mount_dir="$(make_temp_dir "${TMPDIR:-/tmp}/ved-windows.XXXXXX")"
    script_dir="$(make_temp_dir "${TMPDIR:-/tmp}/ved-shell.XXXXXX")"

    if [[ -n "${VED_GUI_UID:-}" && "${VED_GUI_UID}" != "0" ]]; then
        for dir in "$mount_dir" "$script_dir"; do
            chown "$VED_GUI_UID:${VED_GUI_GID:-$VED_GUI_UID}" "$dir" ||
                die "$(t windows_temp_failed "$dir")"
        done
    fi
    VED_WINDOWS_SCRIPT_DIR="$script_dir"
    powershell_prepare_history >/dev/null ||
        die "$(t windows_temp_failed "$script_dir")"

    windows_mount_partition "$VED_ROOT_PARTITION" "$mount_dir"
    VED_WINDOWS_MOUNT="${VED_WINDOWS_MOUNT:-$mount_dir}"

    if [[ "$VED_UPDATE_SHOW_STATUS" -eq 1 ]]; then
        windows_show_update_status
        return 0
    fi

    profile="$(powershell_write_profile)"

    if [[ "$VED_SHELL" == "update" ]]; then
        # Prefer staging on the Windows partition so the generated .cmd and the
        # packages are still there after booting into Windows/WinRE.
        if [[ "$VED_WINDOWS_WRITE" -eq 1 ]]; then
            staged="$VED_WINDOWS_MOUNT/VEDUpdates"
            if mkdir -p "$staged" 2>/dev/null; then
                VED_UPDATE_STAGE_DIR="$staged"
                VED_UPDATE_WINDOWS_PATH="${VED_WINDOWS_DRIVE}:\\VEDUpdates"
            else
                warn "$(t powershell_update_stage_failed "$staged")"
            fi
        fi
        if [[ -z "$VED_UPDATE_STAGE_DIR" ]]; then
            VED_UPDATE_STAGE_DIR="$script_dir/updates"
            mkdir -p "$VED_UPDATE_STAGE_DIR" ||
                die "$(t windows_temp_failed "$VED_UPDATE_STAGE_DIR")"
            VED_UPDATE_WINDOWS_PATH=""
            warn "$(t powershell_update_stage_ro)"
        fi
        if [[ "$VED_UPDATE_AUTO" -eq 1 ]]; then
            VED_UPDATE_APPLY_SCRIPT="$VED_UPDATE_STAGE_DIR/ved-auto-apply.ps1"
        else
            VED_UPDATE_APPLY_SCRIPT="$VED_UPDATE_STAGE_DIR/apply-ved-updates.cmd"
        fi
        helper="$(powershell_write_update_helper)"
    fi

    case "$VED_SHELL" in
        cmd) powershell_run_cmd "$command" ;;
        update)
            if [[ "$VED_UPDATE_VM" -eq 1 ]]; then
                powershell_update_vm
            elif [[ "$VED_UPDATE_AUTO" -eq 1 ]]; then
                powershell_update_auto
            else
                powershell_run_update "$profile" "$helper" "$command"
            fi
            ;;
        *) powershell_run_pwsh "$profile" "$command" ;;
    esac
}
