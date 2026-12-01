VED_MESSAGES+=(
    [warn_prefix]="AVISO:"
    [error_prefix]="ERROR:"
    [unknown_option]="Opción desconocida: %s"
    [unexpected_argument]="Argumento inesperado: %s"
    [config_missing]="No se encuentra el archivo de configuración: %s"
    [root_required]="Este script debe ejecutarse con privilegios de administrador."
    [rerun_sudo]="Reiniciando el script mediante sudo..."
    [sudo_password_prompt]="Contraseña de administrador: "
    [sudo_password_incorrect]="Contraseña incorrecta, inténtalo de nuevo."
    [sudo_failed]="No se han podido obtener privilegios de administrador."
    [gui_user_error]="No se ha podido identificar al usuario de la sesión gráfica."
    [execute_from_session]="Ejecute el script desde una sesión gráfica de escritorio normal."
    [runtime_missing]="No existe el directorio de ejecución de la sesión gráfica: %s"
    [runtime_prepare_failed]="No se ha podido crear el directorio de ejecución de la sesión gráfica: %s"
    [guest_uid_mismatch]="El UID del usuario invitado (%s) difiere del UID del host (%s); usar la pantalla del host puede fallar. Pruebe --gui nested."
    [missing_command]="No se encuentra el comando necesario: %s"
    [missing_file]="No se encuentra el archivo necesario: %s"
    [cleanup]="Limpiando archivos temporales..."
    [cleanup_done]="Limpieza terminada."
    [keeping_temp]="Los archivos temporales se han conservado en: %s"
    [backend_invalid]="Backend no válido: %s"
    [guest_os_invalid]="Sistema operativo invitado no válido: %s"
    [storage_invalid]="Modo de almacenamiento no válido: %s"
    [display_invalid]="Modo de pantalla no válido: %s"
    [accel_invalid]="Modo de aceleración no válido: %s"
    [tpm_invalid]="Modo de TPM no válido: %s"
    [unknown_language]="Idioma no soportado: %s"
    [usage]="ved - Dispositivos y sistemas virtuales

Uso:
  ved [opciones]

Ejecuta sin opciones para ver un menú interactivo.

Backends:
  qemu                  Arranca un disco físico, partición o imagen en QEMU/KVM
  chroot                Monta un Linux instalado y entra con chroot
  nspawn                Monta un Linux instalado y lo ejecuta con systemd-nspawn
  docker                Descarga una imagen OCI y ejecuta su rootfs con chroot
  powershell            Monta una partición Windows y abre pwsh o cmd (sin VM)
  install               Aplica una imagen de Windows a una partición con wimlib (sin VM)
  install-config        Habilita un administrador offline y omite OOBE en una instalación existente
  snapshot              Copia o restaura una partición Windows (archivos o imagen raw)
  drivers               Audita drivers de Windows y prepara paquetes locales o verificados de DriverDex
  uefi                  Examina y elimina entradas de arranque UEFI con efibootmgr

Opciones comunes:
  -b, --backend NOMBRE  qemu, chroot, nspawn, docker, powershell, install, install-config, snapshot, drivers o uefi (por defecto: qemu)
  -L, --lang CÓDIGO     Código de idioma: en, es (por defecto: el del entorno)
  -d, --disk DISPOSITIVO
                        Disco físico, por ejemplo /dev/nvme0n1
  -i, --image REF       Archivo de imagen de disco (QEMU) o referencia OCI (Docker)
  -p, --partition DISP  Partición raíz de Linux (chroot/nspawn) o partición Windows
      --esp DISPOSITIVO Partición EFI (se detecta automáticamente)
      --os TIPO         auto, linux o windows (por defecto: auto)
      --efi-loader RUTA Cargador EFI relativo a la ESP, o vacío para el menú UEFI
      --storage MODO    temp o persistent (por defecto: preguntar)
      --ram TAMAÑO      Memoria, por ejemplo 8G u 8192M
      --cpus N          Número de CPUs virtuales
      --accel MODO      auto, kvm o tcg (por defecto: auto)
      --tpm             Activa el TPM físico o uno software
      --no-tpm          Desactiva el TPM
      --secure-boot     Usa el firmware OVMF con Secure Boot
      --boot-menu       Muestra el menú de arranque de QEMU (por defecto)
      --no-boot-menu    Oculta el menú de arranque de QEMU
      --network MODO    user o none (por defecto: user)
      --usb VID:PID     Pasa un dispositivo USB a la VM; se puede repetir
      --usb-auto MODO   auto: pasa webcam y Bluetooth, ofrece teléfonos; all:
                        también pasa teléfonos; none: desactiva (por defecto: auto)
      --no-usb          No detecta dispositivos USB automáticamente
      --reset-bluetooth VID:PID
                        Reinicia un dispositivo USB al arrancar la VM
      --display MODO    auto, spice-gl, spice, gtk-gl, gtk, sdl, vnc o none
      --gl              Fuerza la aceleración OpenGL
      --no-gl           Desactiva la aceleración OpenGL
      --render-node DISP
                        Fuerza un nodo de render DRM, por ejemplo /dev/dri/renderD128
      --user NOMBRE     Usuario a usar dentro de chroot o nspawn
  -c, --command ORDEN   Orden a ejecutar en chroot, nspawn o powershell
      --shell NOMBRE    Backend powershell: pwsh, cmd o update (por defecto: pwsh)
      --windows-write   Monta la partición Windows en lectura/escritura
      --windows-ro      Fuerza solo lectura (útil para anular un archivo de configuración)
      --windows-drive L Letra de unidad para la partición en pwsh (por defecto: C)
      --iso RUTA|URL    Ruta del ISO de Windows o URL de descarga (backend install)
      --wim RUTA        Ruta de install.wim / install.esd (backend install)
      --target-partition DISP
                        Partición de Windows (backend install / install-config / snapshot / drivers)
      --edition ÍNDICE|NOMBRE
                        Edición de Windows a aplicar (backend install)
      --install-user NOMBRE
                        Usuario de Windows a habilitar/promover o crear en el primer arranque (backend install-config)
      --install-password-file ARCHIVO
                        Contraseña de esa cuenta del primer arranque (backend install-config)
      --format-target   Borra y formatea la partición NTFS de destino antes de aplicar
      --prepare-disk    Crea particiones GPT EFI+MSR+Windows (borra el disco)
      --no-bcd          No crea archivos de arranque de Windows / BCD
      --apply-mode MODO auto, volume o directory (por defecto: auto)
      --bcd-sys RUTA    Usa una herramienta BCD-SYS local en vez de descargarla
      --install-storage DIR
                        Directorio para el ISO descargado y el AppImage de BCD-SYS
      --snapshot-action ACCIÓN
                        Backend snapshot: backup, restore o list
      --snapshot-mode MODO
                        Formato del backup: files (tar) o raw (imagen dd)
      --snapshot-name NOMBRE
                        Nombre del snapshot nuevo o del snapshot a restaurar
      --snapshot-storage DIR
                        Directorio de snapshots (por defecto: ~/.local/share/ved/windows/snapshots)
      --snapshot-partition DISP
                        Partición de Windows para el backend snapshot
      --list-snapshots   Lista los snapshots guardados y sale
      --restore NOMBRE   Restaura un snapshot por nombre o id (implica backend snapshot)
      --snapshot-compress
                        Comprime con zstd si está disponible (por defecto)
      --snapshot-no-compress
                        Guarda archivos tar/img sin comprimir
      --drivers-action ACCIÓN
                         Backend drivers: scan, install, list o download
      --driver-dir DIR  Directorio con archivos INF de drivers de Windows
      --drivers-storage DIR
                         Directorio de informes (por defecto: ~/.local/share/ved/windows/drivers)
      --drivers-partition DISP
                         Partición de Windows para el backend drivers
      --list-driver-reports
                         Lista los informes guardados y sale
      --install-drivers Prepara drivers de --driver-dir (implica backend drivers)
      --driverdex       Descarga de DriverDex los drivers que faltan y los prepara
                        (alias: --download-drivers, --driverdex-download)
      --search-drivers  Busca en DriverDex y muestra candidatos sin descargar
                        (alias: --driverdex-search)
      --driverdex-search-only
                        Con --driverdex, solo busca e informa; nunca descarga paquetes
      --driverdex-report ARCHIVO
                         Informe de drivers que se debe leer (por defecto: el más reciente)
      --driverdex-cache DIR
                         Caché de índice/manifiestos de DriverDex (por defecto: ~/.cache/ved/driverdex)
      --driverdex-output DIR
                         Directorio de drivers descargados y extraídos
      --driverdex-max-candidates N
                         Paquetes a probar por ID de hardware (0 = todos, por defecto: 10)
      --driverdex-start N
                         Índice basado en cero del primer ID de hardware que se procesa
      --driverdex-end N  Índice basado en uno del último ID de hardware que se procesa
      --driverdex-refresh
                         Actualiza el índice y los manifiestos de DriverDex
      --driverdex-download-only
                         Descarga y extrae paquetes sin prepararlos para Windows
      --boot-entry BootXXXX
                         Elimina esta entrada de arranque UEFI (backend uefi; se permiten varias separadas por comas)
      --delete-windows-entries
                         Elimina todas las entradas de Windows Boot Manager detectadas (backend uefi)
      --uefi-list        Solo lista las entradas de arranque UEFI (backend uefi)
      --auto            Windows Update: comprobar, descargar, reiniciar en Windows,
                        aplicar la actualización y volver a Linux
      --auto-vm         Windows Update en QEMU/KVM: prepara las actualizaciones,
                        arranca una copia de Windows en una VM, las aplica y
                        mantiene Linux en ejecución
      --kb KB[,KB]      Limitar la búsqueda automática a KB concretos
                        (implica --auto)
      --update-status   Mostrar el resultado de la última actualización automática
      --update-manual   Abrir una consola manual de actualización/reparación con
                        herramientas de Windows (implica --windows-write salvo --windows-ro)
      --graphical       Comparte pantalla y audio del host con chroot/nspawn
      --boot            Arranca el invitado con systemd-nspawn en vez de una orden
      --session MODE    chroot/nspawn: shell, app, desktop o system (por defecto: preguntar)
      --app CMD         Ejecuta una sola aplicación gráfica (implica --session app)
      --gui TARGET      Muestra la sesión gráfica en el host o en una ventana
                        anidada Xephyr: host o nested (por defecto: preguntar)
      --nested          Atajo de --gui nested
      --arch ARCH       Arquitectura QEMU / imagen Docker: auto, x86_64 o aarch64
      --docker-storage DIR
                        Directorio persistente de imágenes y rootfs OCI
      --docker-reset    Reconstruye el rootfs Docker a partir de las capas de imagen
      --docker-list     Lista las imágenes Docker/OCI en caché
      --docker-prune    Elimina imágenes en caché sin rootfs guardado

Otras opciones:
      --config ARCHIVO  Carga un archivo de configuración antes de las opciones
      --no-install      No instala paquetes que falten
  -y, --yes             Responde sí a las confirmaciones
  -n, --dry-run         Muestra la orden de QEMU en vez de ejecutarla
      --keep-temp       Conserva los archivos temporales al salir
  -v, --verbose         Muestra información de depuración
  -h, --help            Muestra esta ayuda
  -V, --version         Muestra la versión"
    [select_backend]="Elija un backend:"
    [select_action]="¿Qué quieres hacer?"
    [select_backend_prompt]="Opción [1]: "
    [backend_qemu]="Arrancarlo como máquina virtual (QEMU/KVM)"
    [backend_chroot]="Entrar en un sistema Linux instalado (chroot)"
    [backend_nspawn]="Ejecutar un sistema Linux instalado como contenedor (systemd-nspawn)"
    [backend_powershell]="Abrir PowerShell o cmd en una partición Windows (sin VM)"
    [backend_docker]="Descargar una imagen Docker/OCI y ejecutarla como entorno chroot"
    [select_session]="¿Qué quieres lanzar dentro del sistema?"
    [session_shell]="Un intérprete de órdenes interactivo"
    [session_app]="Una sola aplicación gráfica"
    [session_desktop]="Una sesión de escritorio completa"
    [session_system]="Arrancar todo el sistema (init/systemd)"
    [select_session_prompt]="Opción [1]: "
    [select_gui_target]="¿Dónde se debe mostrar la sesión gráfica?"
    [gui_target_host]="En el escritorio actual (pantalla del host)"
    [gui_target_nested]="En una ventana anidada aparte (Xephyr)"
    [select_gui_target_prompt]="Opción [1]: "
    [select_arch]="Arquitectura del invitado:"
    [arch_x86_64]="x86_64 / amd64 (PC)"
    [arch_aarch64]="aarch64 / arm64 (ARM, Raspberry Pi)"
    [arch_auto]="Detectar automáticamente"
    [select_arch_prompt]="Opción [1]: "
    [app_command_prompt]="Aplicación a ejecutar, por ejemplo firefox: "
    [app_command_missing]="No se especificó ninguna aplicación para --session app."
    [desktop_session_missing]="No se encontró ninguna sesión de escritorio dentro del sistema."
    [desktop_session_incompatible]="No se encontró ninguna sesión de escritorio compatible con el destino de pantalla elegido."
    [desktop_sessions_available]="Entornos de escritorio disponibles:"
    [desktop_session_prompt]="¿Qué entorno desea iniciar? [1]: "
    [gnome_no_x11_nested]="GNOME %s no admite sesiones X11; se usará la pantalla del host."
    [gnome_using_devkit]="Se detectó GNOME %s; se iniciará el shell con mutter-devkit en la pantalla del host."
    [gnome_devkit_missing]="GNOME %s necesita mutter-devkit en el sistema invitado (mutter-dev-bin en Ubuntu); su sesión X11 no funcionará."
    [wayland_socket_unavailable]="No se pudo exportar el socket Wayland del host al entorno de ejecución del invitado; se usará X11."
    [guest_hostname_missing]="No se pudo leer un nombre de host válido de /etc/hostname del invitado; la sesión podría seguir apareciendo como el host."
    [guest_hostname_set_failed]="No se pudo establecer el nombre de host del invitado a %s en su espacio de nombres UTS."
    [uts_unshare_unavailable]="unshare --uts no está disponible; el escritorio invitado podría seguir apareciendo como el host."
    [uts_unshare_failed]="No se pudo crear un espacio de nombres UTS aislado; se continúa sin aislamiento del nombre de host."
    [guest_system_bus_failed]="No se pudo iniciar el bus del sistema D-Bus del invitado; GNOME Shell podría no funcionar correctamente."
    [login1_stub_failed]="No se pudo proporcionar org.freedesktop.login1 / org.gnome.DisplayManager en el bus del sistema del invitado; GNOME Shell puede mostrar errores de sesión."
    [memlock_raise_failed]="No se pudo aumentar el límite de memoria bloqueada; se enmascarará el conmutador FIPS de libgcrypt en el invitado y systemd-nspawn seguirá aplicando RLIMIT_MEMLOCK en sesiones gráficas."
    [guest_fips_mask_failed]="No se pudo enmascarar /etc/gcrypt/fips_enabled en el invitado; GNOME Keyring puede abortar en modo FIPS."
    [system_needs_nspawn]="Arrancar todo el sistema necesita systemd-nspawn, que no está instalado."
    [system_using_nspawn]="Arrancando todo el sistema mediante systemd-nspawn..."
    [nested_unavailable]="Xephyr no está disponible; se usará la pantalla del host."
    [nested_no_host_display]="No se encontró pantalla del host para la ventana anidada; se usará la pantalla del host."
    [nested_started]="Pantalla anidada iniciada en %s."
    [nested_software_gl]="Xephyr no tiene DRI3; la sesión anidada usará renderizado por software."
    [nested_failed]="No se pudo iniciar la pantalla anidada; se usará la pantalla del host."
    [platform_unknown]="Distribución no soportada: %s"
    [pkg_manager_unknown]="No se ha encontrado un gestor de paquetes soportado."
    [installing_dependencies]="Instalando paquetes: %s"
    [dependencies_ready]="Las dependencias están disponibles."
    [install_failed]="Falló la instalación de paquetes: %s"
    [missing_packages]="Faltan paquetes y se pidió --no-install: %s"
    [kvm_missing]="No hay virtualización por hardware; se usará TCG (lento)."
    [kvm_enabled]="La aceleración KVM está activada."
    [no_disks]="No se han encontrado discos físicos."
    [available_disks]="Discos disponibles:"
    [select_disk]="¿Qué disco desea utilizar? [1]: "
    [invalid_selection]="Selección no válida."
    [selected_disk]="Disco seleccionado:"
    [disk_missing]="No existe el disco seleccionado: %s"
    [no_partitions]="No se han encontrado particiones Linux utilizables en: %s"
    [available_partitions]="Particiones raíz de Linux disponibles:"
    [select_partition]="¿Qué partición raíz desea utilizar? [1]: "
    [selected_partition]="Partición seleccionada:"
    [partition_missing]="No existe la partición seleccionada: %s"
    [mounted_disk]="Hay una o más particiones de este disco montadas:"
    [windows_mounted_partition]="La partición Windows %s está montada para escritura en %s. Desmóntela antes de arrancar este disco en QEMU/KVM; los montajes de Linux en el mismo disco se ignoran."
    [no_efi]="No se ha encontrado ninguna partición EFI en: %s"
    [detected_efi]="Partición EFI detectada:"
    [efi_missing]="No existe la partición EFI seleccionada: %s"
    [mounting_source]="Montando la partición EFI original en modo solo lectura..."
    [efi_mount_reused]="Reutilizando el montaje EFI existente %s en %s."
    [luks_partition]="La partición %s es una partición LUKS cifrada. Desbloquéela primero (cryptsetup luksOpen) y use el dispositivo mapeado."
    [lvm_partition]="La partición %s es un volumen físico LVM. Active el grupo de volúmenes (vgchange -ay) y use el dispositivo lógico."
    [efi_loaders]="Cargadores EFI detectados:"
    [no_loaders]="No se han encontrado cargadores EFI en: %s"
    [uefi_menu]="Mostrar el menú UEFI de QEMU"
    [select_loader]="¿Qué cargador desea utilizar? [1]: "
    [selected_loader]="Cargador EFI seleccionado:"
    [loader_missing]="No existe el cargador seleccionado: %s"
    [invalid_efi_loader]="Ruta de cargador EFI no válida: %s"
    [system_memory]="Memoria del equipo:"
    [total_memory]="Memoria total: %s MiB"
    [available_memory]="Memoria disponible aproximadamente: %s MiB"
    [recommended_memory]="Memoria recomendada para la VM: %sG"
    [select_memory]="¿Cuánta memoria desea asignar? [%sG]: "
    [invalid_memory]="Formato no válido. Utilice, por ejemplo: 8G, 16G u 8192M."
    [processors]="Procesadores:"
    [total_processors]="Totales: %s"
    [available_processors]="Disponibles ahora: %s"
    [recommended_processors]="CPUs recomendadas para la VM: %s"
    [select_cpus]="¿Cuántas CPUs desea asignar? [%s]: "
    [invalid_cpus]="Número no válido. Introduzca un valor entre 1 y %s."
    [configuration]="Configuración seleccionada:"
    [backend_label]="Backend: %s"
    [disk_label]="Disco: %s"
    [image_label]="Imagen: %s"
    [partition_label]="Partición: %s"
    [efi_label]="EFI: %s"
    [ram_label]="RAM: %s"
    [cpu_label]="CPUs: %s"
    [storage_label]="Almacenamiento: %s"
    [display_label]="Pantalla: %s"
    [accel_label]="Aceleración: %s"
    [gl_label]="OpenGL: %s"
    [render_label]="Nodo de render: %s"
    [network_label]="Red: %s"
    [guest_label]="Invitado: %s"
    [secure_boot_label]="Secure Boot: %s"
    [graphical_label]="Sesión gráfica: %s"
    [session_label]="Lanzar: %s"
    [gui_label]="Pantalla: %s"
    [arch_label]="Arquitectura: %s"
    [value_enabled]="activado"
    [value_disabled]="desactivado"
    [value_kvm]="KVM (hardware)"
    [value_tcg]="TCG (software, lento)"
    [yes_value]="sí"
    [tmp_label]="Archivos temporales: %s"
    [image_missing]="No existe la imagen de disco: %s"
    [image_format_unknown]="Formato de imagen desconocido: %s"
    [image_and_disk]="Use --image o --disk, pero no ambos."
    [network_invalid]="Modo de red no válido: %s"
    [storage_mode]="Modo de almacenamiento:"
    [temporary_storage]="Temporal: descartar los cambios al salir"
    [persistent_storage]="Persistente: guardar los cambios en el disco"
    [select_storage]="Opción [1]: "
    [temporary_selected]="Modo temporal seleccionado."
    [persistent_selected]="Modo persistente seleccionado."
    [persistent_warning]="ADVERTENCIA: los cambios se escribirán directamente en el disco físico."
    [confirm_persistent]="¿Desea continuar? [s/N]: "
    [confirm_yes]="¿Desea continuar? [S/n]: "
    [invalid_option]="Opción no válida."
    [session_invalid]="Modo de sesión no válido: %s"
    [gui_target_invalid]="Destino de pantalla no válido: %s"
    [arch_invalid]="Arquitectura no válida: %s"
    [aborted]="Cancelado."
    [creating_esp]="Creando la partición EFI virtual temporal..."
    [copying_efi]="Copiando archivos EFI..."
    [creating_vars]="Creando la NVRAM UEFI temporal..."
    [creating_tpm]="Iniciando el TPM software..."
    [tpm_passthrough]="Usando el TPM físico en modo passthrough."
    [tpm_swtpm]="Usando un emulador de TPM software."
    [tpm_disabled]="TPM desactivado."
    [tpm_missing]="No se ha encontrado un TPM físico ni swtpm; TPM desactivado."
    [tpm_in_use]="El TPM software ya está siendo usado por otra VM."
    [secure_boot_enabled]="Firmware con Secure Boot seleccionado."
    [arch_detected]="Arquitectura del invitado detectada: %s"
    [cross_arch_tcg]="Emulando %s con TCG (lento)."
    [aarch64_qemu_missing]="No se encontró qemu-system-aarch64; instálalo para ejecutar imágenes ARM."
    [aavmf_missing]="No se encontró el firmware UEFI ARM (AAVMF/edk2-aarch64); instálalo para arrancar imágenes ARM."
    [aavmf_secure_missing]="Secure Boot para ARM necesita firmware AAVMF seguro de código y variables; instala el paquete seguro AAVMF/edk2-aarch64."
    [no_render_node]="No se ha encontrado ningún nodo de render DRM; OpenGL desactivado."
    [render_node]="Nodo de render OpenGL: %s"
    [gl_disabled]="Aceleración OpenGL desactivada."
    [starting_qemu]="Arrancando QEMU..."
    [qemu_command]="Orden de QEMU:"
    [waiting_spice]="Esperando al servidor SPICE..."
    [spice_ready]="QEMU está escuchando en el socket SPICE."
    [spice_error]="No se ha podido crear el socket SPICE: %s"
    [qemu_failed]="No se ha podido arrancar QEMU."
    [qemu_log]="Registro de QEMU: %s"
    [qemu_stopped]="QEMU se ha detenido."
    [qemu_running]="QEMU está en ejecución. Cierra la ventana o pulsa Ctrl+C para detenerlo."
    [headless_running]="QEMU se está ejecutando sin pantalla. Pulsa Ctrl+C para detenerlo."
    [no_display]="No se ha encontrado un modo de pantalla utilizable. Prueba --display none o instala un visor."
    [trying_display]="Probando el modo de pantalla: %s"
    [display_fallback]="El modo de pantalla falló; probando la siguiente opción."
    [display_active]="Modo de pantalla activo: %s"
    [gl_active]="Aceleración OpenGL activa en: %s"
    [connecting_viewer]="Conectando con el visor gráfico..."
    [graphical_user]="Usuario gráfico: %s"
    [resize_hint]="Puede redimensionar la ventana."
    [no_viewer]="No se ha encontrado ningún visor SPICE. Conéctese manualmente a: %s"
    [viewer_failed]="El visor se cerró; la VM sigue en marcha. Pulse Ctrl+C para detenerla."
    [vnc_listening]="VNC está escuchando en 127.0.0.1:5900."
    [guest_os_linux]="Invitado Linux detectado."
    [guest_os_windows]="Invitado Windows detectado."
    [guest_os_unknown]="No se ha podido detectar el sistema invitado; se asume Linux."
    [guest_os_forced]="Sistema invitado forzado a: %s"
    [usb_passthrough]="Pasando el dispositivo USB a la VM: %s"
    [usb_not_found]="No se ha encontrado el dispositivo USB; se omite: %s"
    [usb_invalid]="Identificador USB no válido (se espera VID:PID): %s"
    [usb_auto_webcam]="Webcam detectada automáticamente: %s"
    [usb_auto_bluetooth]="Adaptador Bluetooth detectado automáticamente: %s"
    [usb_auto_android]="Pasando dispositivo Android: %s"
    [usb_offer_android]="¿Pasar el dispositivo Android \"%s\" a la VM? [S/n]: "
    [usb_skipped]="Dispositivo USB omitido: %s"
    [usb_auto_disabled]="Detección automática de USB desactivada."
    [usb_auto_invalid]="Modo de detección USB no válido: %s"
    [usb_label]="USB: %s"
    [bluetooth_reset]="Reiniciando el dispositivo USB: %s"
    [bluetooth_not_found]="No se ha encontrado el dispositivo USB que se quería reiniciar: %s"
    [bluetooth_reset_done]="Reinicio del dispositivo USB completado: %s"
    [audio_enabled]="Audio activado con el controlador: %s"
    [audio_disabled]="Audio desactivado."
    [chroot_mounting]="Montando la partición raíz de Linux..."
    [chroot_ready]="La raíz de Linux está lista en: %s"
    [chroot_entering]="Entrando en chroot como usuario: %s"
    [chroot_command]="Ejecutando una orden en chroot: %s"
    [chroot_shell]="Abriendo un intérprete de órdenes en el chroot."
    [chroot_graphical]="Compartiendo la pantalla y el audio del host en un directorio de ejecución privado."
    [chroot_security_warning]="chroot no es una frontera de seguridad; úselo solo con un sistema instalado de confianza."

    [docker_chroot_warning]="La imagen se extrae en un directorio normal y se ejecuta con chroot. No es un contenedor: no hay daemon Docker, espacios de nombres, cgroups ni frontera de seguridad."
    [docker_skopeo_missing]="Se necesita skopeo para descargar imágenes Docker/OCI."
    [docker_tar_missing]="Se necesita tar para extraer capas de imágenes Docker/OCI."
    [docker_image_missing]="No se especificó ninguna referencia de imagen OCI."
    [docker_image_prompt]="Imagen OCI a ejecutar, por ejemplo alpine:latest: "
    [docker_image_and_disk]="Use --image o --disk/--partition, pero no ambos."
    [docker_pulling]="Descargando imagen OCI %s..."
    [docker_image_cached]="Usando la imagen OCI en caché %s."
    [docker_pull_failed]="No se pudo descargar la imagen OCI %s."
    [docker_metadata_failed]="No se pudo leer la configuración de la imagen OCI."
    [docker_image_removed]="Se eliminó la imagen en caché %s."
    [docker_system_unsupported]="Arrancar un sistema completo no es compatible con imágenes Docker; use chroot o nspawn."
    [docker_platform_mismatch]="La plataforma de imagen OCI %s no coincide con este host (%s)."
    [docker_zstd_missing]="Se necesita zstd para extraer esta capa Docker/OCI."
    [docker_unsafe_layer]="Se rechazó una ruta no segura en una capa OCI: %s"
    [docker_layer_missing]="Falta el blob de la capa OCI: %s"
    [docker_layer_failed]="No se pudo extraer la capa OCI %s."
    [docker_layer_apply]="Aplicando capa OCI %s..."
    [docker_rootfs_reset]="Recreando el rootfs Docker %s a partir de las capas de imagen."
    [docker_rootfs_failed]="No se pudo preparar el rootfs Docker."
    [docker_workdir_missing]="El directorio de trabajo de la imagen %s no existe en el rootfs; se usará /."
    [docker_home_prepared]="Se creó y se ajustó la propiedad del directorio personal del usuario de la imagen %s."
    [chroot_no_user]="No se ha encontrado un usuario utilizable dentro del chroot; se usará root."
    [chroot_unmount]="Desmontando los sistemas de archivos del chroot..."
    [chroot_bind_failed]="No se pudo montar por bind: %s"
    [nspawn_missing]="systemd-nspawn no está instalado; instale systemd-container o systemd."
    [nspawn_starting]="Arrancando systemd-nspawn..."
    [nspawn_boot]="Arrancando el contenedor con systemd-nspawn..."
    [nspawn_shell]="Abriendo un intérprete de órdenes en el contenedor."
    [nspawn_command]="Ejecutando una orden en el contenedor: %s"
    [nspawn_graphical]="Compartiendo la pantalla, el audio y la GPU del host en un directorio de ejecución privado."
    [nspawn_requires_systemd]="La raíz seleccionada no parece una instalación con systemd."
    [confirm_run]="¿Arrancar ahora? [S/n]: "
    [no_tty]="Esta operación necesita una terminal interactiva o que se indiquen las opciones necesarias."
    [dry_run]="Simulación: se ejecutaría la siguiente orden:"
    [auto_value]="auto"
    [press_enter]="Pulse Intro para continuar..."
    [nspawn_stopping]="Deteniendo el contenedor: %s"
    [nspawn_rebooting]="Reiniciando el contenedor: %s"
    [nspawn_powering_off]="Apagando el contenedor: %s"
    [nspawn_status_hint]=" Ctrl+A luego: [S]Detener  [R]Reiniciar  [P]Apagar  [Q]Salir ved "
    [nspawn_status_hint_cmd]=" Modo comando: [S]Detener  [R]Reiniciar  [P]Apagar  [Q]Salir  [Esc] cancelar "
    [nspawn_status_machine]=" Máquina: %s  PID: %s "
    [select_shell]="¿Qué intérprete de Windows desea?"
    [shell_pwsh]="PowerShell 7 (pwsh nativo, sin VM)"
    [shell_cmd]="cmd (capa de compatibilidad Wine, sin VM)"
    [shell_update]="Preparación de Windows Update (pwsh con red, empaqueta para aplicar sin conexión)"
    [shell_update_auto]="Actualización automática de Windows (comprobar, descargar, instalar y reiniciar; totalmente automática)"
    [shell_update_auto_vm]="Actualización automática de Windows en QEMU/KVM (Linux no se reinicia)"
    [shell_update_manual]="Consola de actualización (manual, herramientas de reparación)"
    [select_shell_prompt]="Opción [1]: "
    [shell_invalid]="Intérprete de Windows no válido: %s"
    [shell_user_invalid]="No se pudo determinar el directorio personal del usuario: %s"
    [windows_drive_invalid]="Letra de unidad de Windows no válida: %s"
    [windows_update_kb_invalid]="Lista de números KB no válida: %s"
    [windows_update_powershell_only]="Las opciones de Windows Update requieren el backend powershell."
    [windows_update_auto_conflict]="--auto y --update-status no se pueden usar juntos."
    [windows_update_auto_shell_conflict]="--auto requiere el intérprete update."
    [windows_update_auto_requires_write]="--auto necesita acceso de escritura a la partición Windows. No lo combine con --windows-ro."
    [windows_no_partition]="No se ha encontrado ninguna partición NTFS o BitLocker en: %s"
    [windows_partitions]="Particiones Windows detectadas:"
    [windows_select_partition]="¿Qué partición Windows desea usar? [1]: "
    [windows_selected_partition]="Partición Windows seleccionada:"
    [windows_mounting]="Montando la partición Windows..."
    [windows_ready]="Partición Windows lista en: %s"
    [windows_mount_failed]="No se pudo montar la partición Windows: %s"
    [windows_ntfs_inconsistent]="NTFS en %s está inconsistente (\$MFTMirr no coincide con \$MFT). Primero ejecute 'sudo ntfsfix %s' en Linux para reparar la copia del MFT y quitar el flag dirty; después arranque Windows y ejecute 'chkdsk C: /f /r' en un símbolo con privilegios. Reinicie dos veces antes de reintentar. VED no escribirá en un sistema de archivos dañado."
    [windows_temp_failed]="No se pudo preparar el directorio temporal del intérprete de Windows: %s"
    [windows_bitlocker]="La partición %s está cifrada con BitLocker. Descífrela primero (por ejemplo con dislocker) y pase el dispositivo descifrado con --partition."
    [windows_ntfs_missing]="No hay soporte para ntfs-3g ni para ntfs3 del núcleo. Instale ntfs-3g."
    [windows_hibernated]="La partición Windows está hibernada o no se puede montar para escritura de forma segura (Inicio rápido). Arranca Windows una vez, apágalo limpiamente y desactiva el Inicio rápido, o deja la partición en solo lectura."
    [windows_writable_warning]="ADVERTENCIA: los cambios se escribirán directamente en la partición Windows."
    [windows_write_existing_mount]="La partición ya está montada; no se pueden cambiar las opciones de lectura/escritura. Se usará el montaje existente."
    [windows_using_existing_mount]="Usando el punto de montaje existente: %s"
    [windows_rw_value]="lectura/escritura"
    [windows_ro_value]="solo lectura"
    [windows_drive_label]="Unidad Windows: %s"
    [windows_access_label]="Acceso: %s"
    [shell_label]="Intérprete: %s"
    [powershell_missing]="PowerShell 7 (pwsh) no está instalado."
    [powershell_profile]="Asignando la unidad %s: a la partición Windows."
    [powershell_shell]="Abriendo un intérprete interactivo de PowerShell."
    [powershell_command]="Ejecutando comando de PowerShell: %s"
    [powershell_update_shell]="Abriendo el terminal de preparación de Windows Update. Las actualizaciones no se pueden aplicar desde Linux; ejecute el script generado tras arrancar Windows."
    [powershell_manual_shell]="Abriendo la consola manual de actualización/reparación. Ejecute Show-VedRepairHelp para ver los comandos de Windows disponibles."
    [powershell_chntpw_missing]="chntpw no está instalado. Instálalo para listar o modificar usuarios de Windows sin arrancar."
    [windows_update_manual_conflict]="--update-manual no se puede usar con --auto, --auto-vm ni --update-status."
    [powershell_update_command]="Ejecutando comando de preparación de Windows Update: %s"
    [powershell_update_stage_ro]="La partición Windows es de solo lectura; los paquetes se prepararán en un directorio temporal. Use --windows-write para guardarlos en la partición Windows."
    [powershell_update_stage_failed]="No se pudo crear el directorio de preparación en la partición Windows: %s"
    [windows_update_dry_run]="Simulación: no se descargarán paquetes ni se reiniciará la máquina."
    [windows_update_checking]="Comprobando la versión de Windows sin conexión y el catálogo de Microsoft Update..."
    [windows_update_discovery_failed]="No se pudieron comprobar o preparar los paquetes de Windows Update. Consulte ved-update-discovery.log en el directorio de preparación."
    [windows_update_plan_invalid]="El plan de Windows Update preparado contiene valores no válidos; no se ha aplicado nada."
    [windows_update_up_to_date]="Windows ya tiene la actualización acumulativa más reciente; no hace falta reiniciar."
    [windows_update_found]="Se encontró %s para la versión de Windows sin conexión. Preparando %s paquete(s)."
    [windows_update_auto_warning]="ACTUALIZACIÓN AUTOMÁTICA DE WINDOWS: ved cambiará el arranque de Windows, reiniciará en Windows, aplicará la actualización y volverá a Linux."
    [windows_update_auto_confirm]="¿Continuar con la actualización automática? [s/N]: "
    [windows_update_apply_ready]="Se preparó el script de inicio elevado de Windows: %s"
    [windows_update_http_missing]="curl o wget es necesario para descubrir los paquetes de Windows Update."
    [windows_update_uefi_missing]="La actualización automática de Windows requiere UEFI con efibootmgr y una entrada Windows Boot Manager."
    [windows_update_efibootmgr_missing]="Se necesita efibootmgr para la actualización automática de Windows. Instale el paquete efibootmgr o permita que VED instale las dependencias."
    [windows_update_boot_entry_missing]="No se encontró ninguna entrada UEFI de Windows Boot Manager. Revise 'efibootmgr -v' y agregue o repare la entrada de arranque de Windows."
    [windows_update_creating_boot_entry]="No existe una entrada de Windows Boot Manager; creándola desde la partición EFI del disco seleccionado..."
    [windows_update_boot_entry_created]="Entrada UEFI de Windows Boot Manager creada: Boot%s"
    [windows_update_boot_entry_create_failed]="No se pudo crear la entrada UEFI de Windows Boot Manager. Revise la partición EFI del disco seleccionado y ejecute 'efibootmgr -v'."
    [windows_update_boot_entry_dry_run]="Se crearía una entrada UEFI de Windows Boot Manager desde el disco seleccionado."
    [windows_update_bootnext_busy]="UEFI BootNext ya apunta a Boot%s; bórrelo antes de usar --auto."
    [windows_update_boot_entry_found]="Entrada UEFI de Windows Boot Manager: Boot%s"
    [windows_update_setting_bootnext]="Configurando BootNext de UEFI para Windows (una sola vez)..."
    [windows_update_bootnext_failed]="No se pudo configurar BootNext de UEFI para Windows Boot Manager."
    [windows_update_boot_restore_ready]="Se guardó el orden de arranque UEFI original; un servicio único de Linux lo restaurará tras el reinicio de vuelta."
    [windows_update_boot_restore_unavailable]="No se pudo preparar la restauración automática del orden de arranque; compruebe BootOrder de UEFI si la máquina no vuelve a Linux."
    [windows_update_boot_restore_failed]="No se pudo preparar el servicio único de restauración del orden de arranque en Linux."
    [windows_update_rebooting]="Windows Update está preparado. Reiniciando en Windows; la máquina volverá a Linux tras la actualización."
    [windows_update_reboot_failed]="No se pudo reiniciar la máquina. La entrada de inicio de Windows sigue preparada."
    [windows_update_gpo_failed]="No se pudo preparar el script de inicio único de Windows."
    [windows_update_vm_warning]="ACTUALIZACIÓN AUTOMÁTICA DE WINDOWS EN QEMU/KVM: ved preparará la actualización, arrancará una copia privada de este disco en una VM y la aplicará allí. El anfitrión Linux y su orden de arranque UEFI no se reinician ni se modifican."
    [windows_update_vm_confirm]="¿Continuar con la actualización en la máquina virtual? [s/N]: "
    [windows_update_vm_discovering]="Comprobando la versión de Windows sin conexión y el catálogo de Microsoft Update..."
    [windows_update_vm_qemu_missing]="QEMU/KVM y qemu-img son necesarios para la actualización de Windows en máquina virtual."
    [windows_update_vm_partition_failed]="No se pudo determinar el rango de bytes de la partición Windows seleccionada."
    [windows_update_vm_bootloader_failed]="No se pudo encontrar el cargador de Windows en la partición EFI del disco seleccionado."
    [windows_update_vm_overlay_probe_failed]="No se pudo inspeccionar el resultado de la VM antes de escribirlo. La partición Windows real no se modificó."
    [windows_update_vm_creating_overlay]="Creando una copia QEMU de escritura diferida de %s..."
    [windows_update_vm_esp_ready]="Se preparó una partición EFI virtual temporal para la VM."
    [windows_update_vm_starting]="Arrancando Windows en QEMU/KVM. Espere a que termine la actualización y la VM se apague..."
    [windows_update_vm_waiting_shutdown]="El visor gráfico se cerró. Esperando a que Windows apague la VM..."
    [windows_update_vm_shutdown_timeout]="Se agotó el tiempo de espera para que Windows apagara la VM; deteniendo la máquina virtual."
    [windows_update_vm_no_qemu]="La máquina virtual no terminó limpiamente."
    [windows_update_vm_merging]="Aplicando %s rango(s) de disco modificado(s) a la partición Windows..."
    [windows_update_vm_restoring]="La actualización de la VM no se completó; restaurando la partición Windows original."
    [windows_update_vm_no_status]="La VM no escribió un resultado de Windows Update. La partición original se restauró."
    [windows_update_vm_log_saved]="Se guardó el registro de la VM en %s para su inspección."
    [windows_update_vm_no_merge]="El resultado de la VM no fue correcto (%s); la partición Windows real no se modificó."
    [windows_update_vm_failed]="La actualización automática de Windows en QEMU/KVM falló. El anfitrión no se reinició."
    [windows_update_vm_success]="La actualización automática de Windows en QEMU/KVM terminó. El anfitrión Linux no se reinició."
    [windows_update_status_title]="Resultado de la última actualización automática de Windows:"
    [windows_update_no_status]="No se encontró un archivo de estado de actualización automática en la partición Windows."
    [wine_needs_user]="Wine no puede ejecutarse como root. Ejecute ved con sudo desde su usuario normal para usar el intérprete cmd."
    [wine_prefix_failed]="No se pudo inicializar el prefijo de Wine; es posible que cmd no arranque."
    [cmd_shell]="Abriendo un intérprete cmd interactivo (Wine). La partición Windows es la unidad W:."
    [cmd_command]="Ejecutando comando cmd: %s"

    [backend_install]="Instalar Windows en una partición (wimlib, sin VM)"
    [backend_install_config]="Configurar una instalación de Windows existente (admin offline / OOBE)"
    [backend_snapshot]="Copiar o restaurar una partición Windows (archivos o imagen raw)"
    [backend_drivers]="Auditar drivers de Windows e instalar paquetes locales o de DriverDex"
    [backend_uefi]="Examinar y eliminar entradas de arranque UEFI (efibootmgr)"
    [install_select_disk]="¿En qué disco quieres instalar Windows?"
    [install_disk_warning]="AVISO: la partición elegida será sobrescrita. Haz una copia de seguridad antes."
    [install_select_partition]="¿Qué partición debe recibir Windows?"
    [install_select_esp]="¿Qué partición EFI debe recibir los archivos de arranque?"
    [install_no_partitions]="No se encontraron particiones en %s. Se creará una tabla GPT en su lugar."
    [install_prepare_option]="Crear una nueva tabla GPT (EFI + MSR + Windows) y borrar el disco"
    [install_preparing_partitions]="Preparando particiones GPT en %s..."
    [install_wiping_disk]="Borrando firmas de sistemas de archivos en %s..."
    [install_creating_partitions]="Creando particiones GPT en %s..."
    [install_refresh_partitions]="Actualizando la tabla de particiones en %s..."
    [install_partitions_ready]="Preparadas la partición EFI %s y la partición de Windows %s."
    [install_select_source]="¿De dónde se obtiene la imagen de Windows?"
    [install_source_local_iso]="Un archivo ISO de Windows local"
    [install_source_url]="Descargar un ISO de Windows desde una URL"
    [install_source_wim]="Un archivo install.wim / install.esd local"
    [install_source_cached]="Usar ISO ya descargada: %s"
    [install_format_target_prompt]="¿Formatear la partición de destino antes de aplicar la imagen? [S/n]: "
    [install_iso_prompt]="Ruta del ISO de Windows: "
    [install_url_prompt]="URL directa de descarga del ISO: "
    [install_wim_prompt]="Ruta de install.wim o install.esd: "
    [install_source_missing]="No se indicó ningún ISO, URL ni archivo WIM de Windows."
    [install_source_conflict]="Usa --iso o --wim, pero no ambos."
    [install_iso_missing]="El ISO de Windows no existe o no se puede leer: %s"
    [install_iso_cached]="Usando el ISO de Windows descargado: %s"
    [install_reuse_cached]="¿Reutilizar el ISO descargado anteriormente %s? [S/n]: "
    [install_redownloading]="Borrando el ISO en caché y descargándolo de nuevo: %s"
    [install_resuming_download]="Reanudando la descarga interrumpida: %s"
    [install_cached_url_changed]="El archivo en caché %s se descargó desde otra URL."
    [install_mounting_iso]="Montando el ISO de Windows en solo lectura..."
    [install_wim_in_iso_missing]="No se encontró sources/install.wim ni sources/install.esd en: %s"
    [install_wim_missing_file]="El archivo WIM/ESD no existe o no se puede leer: %s"
    [install_wimlib_missing]="Se necesita wimlib-imagex (o wimapply) para instalar Windows desde Linux."
    [install_wiminfo_failed]="No se pudieron leer las imágenes de Windows en: %s"
    [install_no_editions]="No se encontraron ediciones de Windows en: %s"
    [install_editions]="Ediciones de Windows disponibles:"
    [install_edition_prompt]="¿Qué edición quieres instalar? [1]: "
    [install_edition_selected]="Edición de Windows seleccionada: %s"
    [install_edition_invalid]="Edición de Windows no válida: %s"
    [install_apply_mode_invalid]="Modo de aplicación WIM no válido: %s (usa auto, volume o directory)"
    [install_edition_label]="Edición: %s"
    [install_source_label]="Imagen de Windows: %s"
    [install_target_label]="Partición de destino: %s"
    [install_user_label]="Administrador: %s"
    [install_bcd_label]="Archivos de arranque (BCD): %s"
    [install_system_disk_refused]="No se puede reparticionar el disco del sistema en ejecución: %s"
    [install_target_mounted]="La partición de Windows %s está montada en %s; desmóntala primero."
    [install_esp_reused]="Reutilizando el montaje EFI existente %s en %s."
    [install_esp_readonly]="El montaje EFI %s es de solo lectura; vuelve a montarlo en lectura/escritura."
    [install_select_disk_prompt]="Seleccione el disco de destino [1]: "
    [install_select_partition_prompt]="Seleccione la partición de Windows [1]: "
    [install_select_esp_prompt]="Seleccione la partición EFI [1]: "
    [install_partition_wrong_disk]="La partición %s no pertenece al disco %s."
    [install_target_not_ntfs]="La partición %s tiene el sistema de archivos %s; formatéala con --format-target primero."
    [install_esp_not_fat]="La partición EFI %s tiene el sistema de archivos %s; formatéala con --format-target primero."
    [install_formatting_target]="Formateando la partición de destino %s como NTFS..."
    [install_formatting_esp]="Formateando la partición EFI %s como FAT32..."
    [install_ntfs_volume_unavailable]="wimlib se compiló sin libntfs-3g; se aplicará en un directorio montado (pueden perderse ACL y uniones NTFS)."
    [install_applying]="Aplicando la imagen de Windows: %s"
    [install_apply_command]="Ejecutando el comando wimlib apply:"
    [install_target_mount_failed]="No se pudo montar la partición de Windows %s en lectura/escritura."
    [install_windows_dir_missing]="La imagen aplicada no contiene el directorio Windows en: %s"
    [install_mounting_esp]="Montando la partición EFI %s..."
    [install_bcd_running]="Reconstruyendo el almacén BCD de Windows (eliminando entradas obsoletas de Windows 10/11)..."
    [install_bcd_command]="Ejecutando el comando BCD:"
    [install_bcd_missing]="BCD-SYS no creó EFI/Microsoft/Boot/BCD; es posible que el disco no arranque."
    [install_bcd_retry_with_esp]="BCD-SYS no encontró automáticamente la partición EFI; se reintenta con la partición seleccionada."
    [install_bcd_failed]="BCD-SYS no ha podido configurar los archivos de arranque de Windows."
    [install_boot_entry_dry_run]="Se crearía una entrada UEFI de Windows Boot Manager si no existiera."
    [install_boot_entry_found]="Entrada UEFI de Windows Boot Manager ya registrada: %s"
    [install_boot_entry_create]="Creando la entrada UEFI de Windows Boot Manager..."
    [install_boot_entry_created]="Entrada UEFI de Windows Boot Manager %s creada."
    [install_boot_entry_failed]="No se ha podido crear la entrada UEFI de Windows Boot Manager: %s"
    [install_boot_order_failed]="No se ha podido actualizar BootOrder UEFI; usa 'ved -b uefi' si es necesario."
    [install_bcd_skipped]="Creación de archivos de arranque omitida (--no-bcd)."
    [install_bcd_sys_missing]="No se encontró BCD-SYS o no es ejecutable: %s"
    [install_bcd_extract_failed]="No se pudo descargar o extraer el AppImage de BCD-SYS."
    [install_http_missing]="Se necesita curl o wget para descargar un ISO de Windows o BCD-SYS."
    [install_downloading]="Descargando %s..."
    [install_download_failed]="No se pudo descargar: %s"
    [install_drying_download]="Simulación: se descargaría %s"
    [install_cache_failed]="No se pudo crear el directorio de descargas: %s"
    [install_unattend_failed]="No se pudo escribir el archivo unattend.xml en: %s"
    [install_password_prompt]="Contraseña de la primera cuenta de Windows (vacío para sin contraseña): "
    [install_firstboot_failed]="No se pudo escribir el script de configuración del primer arranque: %s"
    [install_account_password_invalid]="Contraseña no válida para el script del primer arranque (quita comillas, porcentaje, exclamación, |, &, <, >, ^, barra invertida y paréntesis)"
    [install_target_reused]="Reutilizando el montaje existente de %s en %s."
    [install_target_readonly]="El destino está montado en solo lectura en %s; vuelve a montarlo en lectura/escritura."
    [install_account_user]="Nombre del usuario administrador [%s]: "
    [install_account_invalid]="Nombre de usuario de Windows no válido: %s (usa letras, números, punto, guion o guion bajo; máximo 20 caracteres)"
    [install_account_sam_command]="Habilitando y promoviendo a %s en la SAM offline..."
    [install_account_sam_failed]="No se pudo actualizar la SAM offline para el usuario %s."
    [install_account_activated]="El usuario %s está habilitado y es administrador en la SAM offline."
    [install_sam_tools_missing]="Se necesitan chntpw y sampasswd (paquete chntpw) para editar la SAM offline."
    [install_reged_missing]="Se necesita reged (del paquete chntpw) para editar el registro de Windows sin arrancar."
    [install_hive_missing]="No se encontraron los hive del registro en: %s"
    [install_config_select_partition]="¿Qué instalación de Windows existente se debe configurar?"
    [install_config_select_partition_prompt]="Selecciona la partición de Windows [1]: "
    [install_config_account_prompt]="¿Habilitar un administrador y omitir OOBE en este Windows instalado? [S/n]: "
    [install_config_user_required]="Indica --install-user NOMBRE o responde la pregunta del usuario."
    [install_config_user_missing]="El usuario %s no está en la SAM offline. Un script del primer arranque lo creará."
    [install_config_preparing]="Preparando la cuenta del primer arranque para %s..."
    [install_config_staged]="Script del primer arranque preparado para %s. Reinicia e inicia sesión una vez para terminar la creación de la cuenta."
    [install_config_skipped]="Configuración offline de Windows omitida."
    [install_config_done]="Configuración offline de Windows aplicada."
    [install_config_reboot_hint]="Apaga Windows correctamente y vuelve a arrancar para entrar al escritorio sin OOBE."
    [install_config_hint]="Después de que Windows arranque una vez, apágalo y ejecuta: ved -b install-config -p %s --install-user NOMBRE"
    [install_reg_failed]="No se pudieron escribir las claves del registro offline: %s"
    [install_reg_command]="Escribiendo las claves para omitir OOBE en el registro de Windows offline..."
    [install_done]="Imagen de Windows aplicada en %s."
    [install_next_hint]="Arranca el equipo de destino en modo UEFI y selecciona este disco para terminar la instalación de Windows."
    [install_stale_entry_hint]="Si una entrada antigua de Windows Boot Manager arranca en recuperación, ejecuta: ved -b uefi --delete-windows-entries"
    [install_after_title]="Instalación terminada. ¿Qué quieres hacer ahora?"
    [install_after_reboot]="Reiniciar el equipo ahora"
    [install_after_qemu]="Arrancar este disco con QEMU/KVM para terminar la instalación de Windows"
    [install_after_none]="Nada (volver a la consola)"
    [install_after_prompt]="Opción [0]: "
    [install_reboot_confirm]="¿Reiniciar el equipo ahora? La sesión actual se interrumpirá. [s/N]: "
    [install_qemu_starting]="Arrancando QEMU/KVM con el disco instalado..."

    # Copias de seguridad de particiones Windows
    [snapshot_action_title]="¿Qué se debe hacer con la partición Windows?"
    [snapshot_action_backup]="Crear una copia (snapshot)"
    [snapshot_action_restore]="Restaurar una copia"
    [snapshot_action_list]="Listar las copias guardadas"
    [snapshot_action_prompt]="Opción [1]: "
    [snapshot_mode_title]="¿Qué formato de copia se debe usar?"
    [snapshot_mode_files]="Archivo de archivos (tar, restauración superpuesta)"
    [snapshot_mode_raw]="Imagen raw de la partición (dd, restauración completa)"
    [snapshot_mode_prompt]="Opción [1]: "
    [snapshot_partition_title]="¿Qué partición Windows se debe copiar?"
    [snapshot_partition_prompt]="Selecciona la partición de Windows [1]: "
    [snapshot_select_prompt]="Selecciona la copia a restaurar [1]: "
    [snapshot_restore_target_title]="¿Dónde deseas restaurar la copia?"
    [snapshot_restore_target_prompt]="Selecciona la partición Windows de destino [1]: "
    [snapshot_format_target_prompt]="¿Formatear la partición de destino %s antes de restaurar? Esto borra todos sus datos. [s/N]: "
    [snapshot_formatting_target]="Formateando la partición de destino %s..."
    [snapshot_format_failed]="No se pudo formatear la partición de destino %s."
    [snapshot_name_prompt]="Nombre del snapshot (vacío para automático): "
    [snapshot_action_required]="Indica --snapshot-action backup|restore|list o ejecuta en modo interactivo."
    [snapshot_action_invalid]="Acción de snapshot no válida: %s"
    [snapshot_mode_invalid]="Modo de snapshot no válido: %s (usa files o raw)"
    [snapshot_partition_required]="Indica --snapshot-partition DISP o --target-partition DISP."
    [snapshot_partition_invalid]="La partición del snapshot no es un dispositivo de bloque: %s"
    [snapshot_partition_mounted]="%s está montada en %s. Desmóntala antes de una copia raw."
    [snapshot_storage_failed]="No se pudo preparar el directorio de snapshots: %s"
    [snapshot_storage_conflict]="El almacenamiento de snapshots está en %s; elige otro --snapshot-storage DIR."
    [snapshot_name_required]="Indica --snapshot-name NOMBRE o --restore NOMBRE."
    [snapshot_not_found]="No se encontró el snapshot: %s"
    [snapshot_archive_missing]="Falta el archivo del snapshot: %s"
    [snapshot_list_title]="Snapshots guardados en %s:"
    [snapshot_list_header]="  ID                              MODO   TAMAÑO       CREADO"
    [snapshot_list_empty]="No hay snapshots en %s."
    [snapshot_creating]="Creando el snapshot %s (%s)..."
    [snapshot_estimate]="Datos estimados: %s; espacio disponible: %s"
    [snapshot_space_insufficient]="No hay espacio suficiente en %s: se necesitan %s y hay %s"
    [snapshot_restore_estimate]="Datos a restaurar: %s; espacio libre en el destino: %s"
    [snapshot_restore_space_insufficient]="No hay espacio suficiente en %s: se necesitan %s y hay %s"
    [snapshot_raw_overwrite_notice]="La restauración raw sobrescribe toda la partición; no hace falta formatearla por separado."
    [snapshot_created]="Snapshot %s creado: %s"
    [snapshot_backup_failed]="No se pudo escribir el archivo del snapshot: %s"
    [snapshot_restore_prompt]="¿Restaurar el snapshot %s en %s? Esto sobrescribe datos de Windows. [s/N]: "
    [snapshot_restore_cancelled]="Restauración cancelada."
    [snapshot_restore_starting]="Restaurando el snapshot %s en %s..."
    [snapshot_restored]="Snapshot %s restaurado."
    [snapshot_restore_failed]="No se pudo restaurar el snapshot en %s."
    [snapshot_mode_mismatch]="El snapshot %s no es del tipo %s."
    [snapshot_target_too_small]="El snapshot necesita %s bytes pero la partición de destino tiene %s bytes."
    [snapshot_action_label]="Acción del snapshot: %s"
    [snapshot_mode_label]="Modo del snapshot: %s"
    [snapshot_target_label]="Partición Windows: %s"
    [snapshot_name_label]="Snapshot: %s"
    [snapshot_storage_label]="Almacenamiento: %s"

    # Auditoría de drivers de Windows y preparación de paquetes locales
    [drivers_action_title]="¿Qué se debe hacer con los drivers de Windows?"
    [drivers_action_scan]="Escanear el hardware y crear un informe"
    [drivers_action_install]="Preparar drivers locales para el próximo arranque de Windows"
    [drivers_action_list]="Listar informes de drivers guardados"
    [drivers_action_download]="Descargar de DriverDex los drivers que faltan y prepararlos"
    [drivers_action_search]="Buscar en DriverDex sin descargar"
    [drivers_action_prompt]="Opción [1]: "
    [drivers_partition_title]="¿Qué partición Windows se debe auditar?"
    [drivers_partition_prompt]="Selecciona la partición de Windows [1]: "
    [drivers_dir_prompt]="Directorio con archivos INF de drivers de Windows: "
    [drivers_action_required]="Indica --drivers-action scan|install|list|download o ejecuta en modo interactivo."
    [drivers_action_invalid]="Acción de drivers no válida: %s"
    [drivers_partition_invalid]="La partición de drivers no es un dispositivo de bloque: %s"
    [drivers_dir_required]="--install-drivers necesita --driver-dir DIR."
    [drivers_dir_invalid]="No se encontró el directorio de drivers: %s"
    [drivers_dir_conflict]="El directorio %s está dentro de la partición Windows; usa una copia fuera de ella."
    [drivers_storage_failed]="No se pudo preparar el almacenamiento de informes: %s"
    [drivers_driverstore_missing]="No se encontró un DriverStore offline en %s; todos los dispositivos se marcarán como ausentes."
    [drivers_list_title]="Informes de drivers guardados en %s:"
    [drivers_list_header]="  INFORME                            TAMAÑO       CREADO"
    [drivers_list_empty]="No hay informes de drivers en %s."
    [drivers_scanning]="Escaneando el hardware y el DriverStore offline de Windows en %s..."
    [drivers_report_title]="Informe de drivers de Windows de VED"
    [drivers_report_created_at]="Creado: %s"
    [drivers_report_target]="Partición Windows: %s"
    [drivers_report_system]="Sistema: %s"
    [drivers_report_header]="  ID DE HARDWARE                          ESTADO"
    [drivers_report_status_installed]="INSTALADO"
    [drivers_report_status_covered]="DRIVER LOCAL DISPONIBLE"
    [drivers_report_status_missing]="FALTA"
    [drivers_report_summary]="IDs de hardware: %s; instalados: %s; cubiertos por drivers locales: %s; faltan: %s"
    [drivers_report_local_dir]="Directorio de drivers locales: %s"
    [drivers_report_created]="Informe escrito en %s (%s faltan de %s IDs de hardware)."
    [drivers_install_starting]="Preparando drivers locales desde %s..."
    [drivers_install_prompt]="¿Preparar %s paquete(s) de drivers coincidentes desde %s para el próximo arranque de Windows? [s/N]: "
    [drivers_install_cancelled]="Preparación de drivers cancelada."
    [drivers_install_no_match]="Ningún INF local coincide con un ID de hardware ausente; no se preparó nada."
    [drivers_install_copy_failed]="No se pudieron copiar los drivers a %s."
    [drivers_install_script_failed]="No se pudo escribir el script de drivers del primer arranque: %s"
    [drivers_install_done]="Drivers preparados en %s. El próximo arranque de Windows ejecutará %s mediante pnputil."
    [drivers_reged_missing]="Se necesita reged (paquete chntpw) para registrar el script de drivers del primer arranque."
    [drivers_hive_missing]="No se encontró el hive del registro SYSTEM de Windows en %s."
    [drivers_reg_failed]="No se pudo escribir el archivo .reg de RunOnce de drivers: %s"
    [drivers_action_label]="Acción de drivers: %s"
    [drivers_target_label]="Partición Windows: %s"
    [drivers_dir_label]="Directorio de drivers locales: %s"
    [drivers_storage_label]="Almacenamiento de informes: %s"
    [drivers_download_prompt]="¿Descargar y preparar drivers para %s ID(s) de hardware? [s/N]: "
    [drivers_report_missing]="No se encontró el informe de drivers o no se puede leer: %s"
    [drivers_jq_missing]="Se necesita jq para leer los manifiestos de DriverDex."
    [drivers_sha256sum_missing]="Se necesita sha256sum para verificar las descargas de DriverDex."
    [drivers_http_missing]="Se necesita curl o wget para descargar datos de DriverDex."
    [drivers_7z_missing]="Se necesita 7z (p7zip) para extraer los paquetes de DriverDex."
    [drivers_driverdex_starting]="Buscando drivers que faltan para %s..."
    [drivers_driverdex_report_ids]="IDs de hardware ausentes en el informe: %s"
    [drivers_driverdex_loading_index]="Cargando el índice de DriverDex..."
    [drivers_driverdex_manifest_cached]="Manifiesto %s/%s en caché: %s"
    [drivers_driverdex_manifest_download]="Descargando manifiesto %s/%s: %s"
    [drivers_driverdex_preparing_index]="Preparando el catálogo de DriverDex..."
    [drivers_driverdex_index_ready]="Catálogo de DriverDex listo: %s drivers"
    [drivers_driverdex_indexing]="Indexando el catálogo de DriverDex..."
    [drivers_driverdex_searching]="Buscando en DriverDex %s IDs de hardware..."
    [drivers_driverdex_search_progress]="Progreso de búsqueda: %s/%s drivers, %s candidatos"
    [drivers_driverdex_index_failed]="No se pudo descargar o leer el índice o los manifiestos de DriverDex."
    [drivers_driverdex_manifest_failed]="No se pudo cargar el manifiesto de DriverDex: %s"
    [drivers_driverdex_no_candidates]="DriverDex no tiene candidatos para los IDs de hardware ausentes."
    [drivers_driverdex_candidates_found]="IDs de hardware con candidatos en DriverDex: %s"
    [drivers_driverdex_trying]="Probando %s: %s (puntuación %s)..."
    [drivers_driverdex_downloading]="Descargando y verificando paquetes de drivers..."
    [drivers_driverdex_part_cached]="Usando parte verificada en caché: %s"
    [drivers_driverdex_part_downloading]="Descargando: %s"
    [drivers_driverdex_part_ok]="Descargado y verificado: %s"
    [drivers_driverdex_part_bad_size]="Descartando parte con tamaño inesperado: %s != %s"
    [drivers_driverdex_part_bad_hash]="Descartando parte con SHA-256 incorrecto: %s"
    [drivers_driverdex_extract_failed]="No se pudo extraer el paquete de drivers: %s"
    [drivers_driverdex_success]="Driver preparado para %s: %s"
    [drivers_driverdex_summary]="%s paquete(s) de drivers preparados. Resultados: %s"
    [drivers_driverdex_results]="Resultados de DriverDex: %s"
    [drivers_driverdex_search_failed]="No se pudieron buscar los candidatos de DriverDex."
    [drivers_driverdex_report_empty]="El informe no tiene IDs de hardware ausentes: %s"
    [drivers_driverdex_number_invalid]="Valor no válido para --driverdex-%s: %s"
    [drivers_driverdex_range_invalid]="Rango de DriverDex no válido: inicio %s, fin %s"

    # Gestor de entradas de arranque UEFI
    [uefi_unavailable]="El firmware UEFI no está disponible (falta /sys/firmware/efi)."
    [uefi_efibootmgr_missing]="Se necesita el comando efibootmgr para gestionar las entradas de arranque UEFI."
    [uefi_list_failed]="No se han podido leer las entradas de arranque UEFI con efibootmgr."
    [uefi_no_entries]="No se han encontrado entradas de arranque UEFI."
    [uefi_entries_title]="Entradas de arranque UEFI:"
    [uefi_active_legend]="El marcador '*' indica que la entrada está activa."
    [uefi_windows_tag]="Windows"
    [uefi_entries_label]="Entradas UEFI que se van a eliminar:"
    [uefi_windows_label]="Eliminar todas las entradas de Windows:"
    [uefi_actions_title]="¿Qué quieres hacer?"
    [uefi_delete_one]="Eliminar una o varias entradas"
    [uefi_delete_windows]="Eliminar todas las entradas de Windows Boot Manager detectadas"
    [uefi_cancel]="Salir sin cambios"
    [uefi_action_prompt]="Opción [0]: "
    [uefi_entry_prompt]="Número de entrada o BootXXXX (separadas por comas, q para cancelar): "
    [uefi_entry_invalid]="Entrada de arranque UEFI no válida: %s"
    [uefi_entry_not_found]="No se ha encontrado la entrada de arranque UEFI: %s"
    [uefi_list_conflict]="--uefi-list no se puede combinar con una opción de eliminación."
    [uefi_action_required]="Selecciona una entrada con --boot-entry, usa --delete-windows-entries o --uefi-list, o ejecuta el modo interactivo."
    [uefi_nothing_selected]="No se ha seleccionado ninguna entrada de arranque UEFI."
    [uefi_delete_summary]="Se eliminarán las siguientes entradas de arranque UEFI: %s"
    [uefi_delete_confirm]="¿Eliminar estas entradas de arranque UEFI? [s/N]: "
    [uefi_deleting]="Eliminando la entrada de arranque UEFI %s..."
    [uefi_delete_failed]="No se ha podido eliminar la entrada de arranque UEFI %s."
    [uefi_done]="Entradas de arranque UEFI eliminadas."
    [confirm_install]="AVISO: esto sobrescribe la partición de destino. ¿Continuar? [s/N]: "
    [confirm_prepare]="AVISO: esto BORRA todo el disco seleccionado y crea nuevas particiones. ¿Continuar? [s/N]: "
)
