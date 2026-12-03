# Plan: U-Boot nuevo y Android 12 (HY300 Pro, H713)

Fecha: 2026-11-26. Estado: PLAN, nada de esto escrito en el dispositivo. Cada paso que escribe en el proyector requiere confirmación explícita.

## Principios
- Criterio: estabilidad, potencia y fluidez sin quemar el dispositivo. Solo hardware real: 1 HDMI, 1 USB, jack = auriculares, botón de encendido, agujero FEL.
- A12 limpio y por defecto: nada de lo borrado en etapas 1-8, launcher y ajustes propios por defecto sin preguntas, no tocar CloseDialog ni térmicos.
- El U-Boot de fábrica NO se sustituye hasta que el nuevo esté probado en RAM por FEL.
- El recovery propio (v10, en boot_a) se conserva: boot único Android+recovery por BCB.
- Nunca se modifica el original; todo sobre copias.

## Estado de partida (hechos)
- Android 11 limpio hasta etapa 8 flasheada. Launcher propio v17 (en /data; la imagen lleva v15).
- FEL funciona: `tools/h713_fel_src/sunxi-tools/sunxi-fel` (fork H713), SoC ID 0x1860.
- U-Boot propio de pruebas compilado (`tools/h713_build/out/`): `u-boot-h713-probe.bin`, `u-boot-installer-probebase.bin` (ums 0 mmc 1, ya usado para escribir boot_a), `bl31.bin`. Base well0nez rama h713-hy310 (no mainline). Sin UART no se ve su consola; el instalador sí arranca (aparece /dev/sdb).
- Fábrica: U-Boot Allwinner 2018 con boot0/FES, carga boot v3 + vendor_boot + super + AVB 2.0.
- Copias de seguridad: `firmware/backup_actual/emmc_full.img` (sha256 verificado) y `firmware/backup_fel/emmc_full_fel.img`.
- Vendor: FCM level 5, vndk 30, solo 32-bit (armeabi-v7a), kernel 5.4.99 ARM32 sin fuentes, Mali-G31 blob r20p0 (GLES 3.2, sin Vulkan), HALs HIDL (audio 6.0, composer 2.2, mapper 2.1, OMX) y tvserver/btvserver/pqcontrol.
- Veredicto: Android 12 viable (máximo oficial con kernel 5.4, 6 diferencias de kconfig); Android 13 experimental; 14+ descartado.

## Riesgos que condicionan el plan
1. Restauración completa por FEL/USB diseñada pero NO probada (requiere update.img con sunxi_mbr/dlinfo). Sin esto no se toca boot0/bootloader/GPT.
2. Disco: ~155 GB libres; un checkout+build de AOSP 12 necesita bastante más. Liberar espacio o usar disco externo.
3. Sin fuentes del kernel BSP: hay que reutilizar kernel y módulos de fábrica tal cual.
4. 1 GB de RAM: perfil low_ram, zram, sin GMS pesado extra.
5. Parches de Allwinner en framework (PhoneWindowManager, HdmiControlService, TvInputHal, PrjScreen/motor_ctr, multi_ir, tvserver) hay que portarlos a A12.

## Etapa 0: red de seguridad (antes de nada)
- 0.1 Verificar integridad de ambos backups (sha256).
- 0.2 Probar restauración por FEL sobre particiones no críticas (boot_b, vendor_boot_b) con el instalador ums, comparando hash tras volcar de vuelta. Resultado en `logs/`.
- 0.3 Localizar/construir un update.img de recuperación completo y probar solo el procedimiento USB (auto_update.txt) en modo lectura/validación; escribir el procedimiento definitivo.
- 0.4 Liberar espacio de disco (objetivo ≥ 400 GB libres) o montar disco externo para AOSP.
- Criterio de salida: restauración por FEL demostrada en al menos una partición de arranque.

## Etapa 1: base Android 11 limpia (hecha)
- Etapas 1-8 flasheadas. Opcional: etapa 9 (launcher v17 en system) y re-verificación manual de keystone, audio, Bluetooth, Miracast y USB.
- Sirve de línea base funcional para comparar con A12.

## Etapa 2: U-Boot nuevo (solo en RAM al principio)
- 2.1 Conseguir consola: UART en pads (si existen) o usb-acm. Sin consola se avanza a ciegas, así que es prioridad.
- 2.2 Cargar por FEL (`sunxi-fel uboot`) variantes: primero probe, luego versión con bootcmd que cargue boot_a/vendor_boot/super sin escribir nada. Vigilar ventilador y lámpara (se encienden al cargar).
- 2.3 Objetivo: arrancar el kernel Android de fábrica desde nuestro U-Boot cargado por FEL, con AVB en modo no bloqueado o equivalente.
- 2.4 Solo tras arranque completo y repetible por FEL se estudia escribir a bootloader_a (siempre dejando bootloader_b de fábrica y con restauración probada de la Etapa 0).
- Rollback: cortar alimentación; el flash no se ha tocado. Tras escritura: restaurar bootloader_a desde backup por FEL.

## Etapa 3: construir Android 12
- 3.1 Entorno de build en contenedor podman (como h713-build), sin ejecutar nada de terceros en el host.
- 3.2 Target arm32 low_ram, vendor level 5 con HALs HIDL existentes; el vendor de fábrica se reutiliza sin recompilar.
- 3.3 Imagen system/product/system_ext propias; super dinámico retrofit A/B igual que ahora.
- 3.4 Portar parches Allwinner siguiendo la lista de "Alcance de los parches de Allwinner en el framework": cada función con prueba.
- 3.5 Kernel de fábrica 5.4.99: comprobar las 6 diferencias de kconfig; las que falten se compensan o se aceptan sin romper VTS básico.
- 3.6 Overlays y launcher propios por defecto; sin paquetes borrados; ajustes propios en vez de Hotack (reescribir Proyección, Red, Bluetooth en el launcher).
- Rollback: se prueba primero en slot de copia (parche de super reversible como las etapas actuales).

## Etapa 4: flasheo de A12 (desde recovery, sin FEL)
- Mismo mecanismo que las etapas actuales: `adb reboot recovery`, check, confirmar, apply; `restore` vuelve a A11 etapa 8.
- U-Boot de fábrica por defecto; el nuevo solo si la Etapa 2 está cerrada.

## Lista de comprobación de hardware tras cada etapa
| Función | Prueba |
|---|---|
| Trapecio/keystone y enfoque | ajuste manual y automático, props persisten tras reinicio |
| Entrada HDMI | señal 1080p/4K, HDCP, CEC si aplica |
| Audio | altavoz, jack (auriculares), SPDIF/ARC si existe |
| WiFi 6 / Bluetooth 5 | conexión, emparejar mando/auriculares |
| Mando IR (multi_ir) | teclas, Home/Ajustes, en recovery |
| Ventilador y temperatura | curva térmica, sin throttling anómalo, vigilar lámpara |
| MEMC / PQ / HDR10 | modos de imagen, pqcontrol |
| Decodificación de vídeo | H.264/H.265/VP9, 4K |
| Miracast y Google Play | cast, instalación de apps |
| USB | disco/teclado, USB host |
| Recovery | entrada por BCB y por botón, aplicar parche |
| Arranque | reinicios en frío repetidos, boot reason, logcat sin crash |

## Orden y puertas de decisión
1. Etapa 0 completa → puerta: restauración FEL demostrada.
2. Etapa 3 puede avanzar en paralelo (solo host) mientras tanto.
3. Etapa 2 (RAM) → puerta: consola disponible.
4. Etapa 4 → puerta: confirmación del usuario por cada escritura.

## Siguiente paso concreto
- Revisar 0.1-0.2 (solo lectura y prueba sobre boot_b) y decidir espacio de disco para AOSP.

## Resultado Etapa 0 (2026-11-26)
- 0.1 HECHO: sha256 de emmc_full.img (20af79bf...) y emmc_full_fel.img (143757ad...) coinciden con los registrados; son dos volcados distintos.
- 0.2 HECHO: ida y vuelta de 64 MiB en boot_b por FEL+ums (patrón aleatorio escrito y leído igual; restaurado, sha256 37ef5ad1... idéntico al previo). boot_b difiere del backup solo en 48-52 MiB (volcados diag documentados); la zona anterior difiere por ser el final de boot_a (recovery v10). Log `logs/etapa0_prueba_restauracion_boot_b_20261126.log`, script `wtest_boot_b_actual.py`. La prueba del 2026-11-24 ya había dado el mismo resultado con boot_b == backup.
- Lo probado: escribir y restaurar por FEL una partición de arranque completa. NO probado: restaurar bootloader/GPT/boot0 completos ni reflasheo con update.img (0.3 pendiente).
- 0.4 pendiente: liberar disco (155 GB libres).

## Replanteo 0.3 y 0.4 (2026-11-26)

### Hallazgos
- Ya tenemos un firmware oficial: `firmware/original/HY300_T08_OTA_2024-04-19-2028.img` (AndroidPC, IMAGEWTY) y un `firmware/restore_build/update_restore.img` construido (2,8 GB, sin probar). La búsqueda web no halló otro update.img verificable: AndroidPCTV ofrece dos enlaces de redirección (`androidpctv.com/download/?link=22b` con root y `link=204`, fecha 2024-10-31, Android 11) sin tamaño ni hash, y well0nez/magcubic-root solo aloja awimg.py (probado en HY310/L018, no HY300 Pro). Ninguno se ha descargado; no hace falta.
- La vía de restauración real es la que ya usamos: BROM FEL (siempre disponible aunque boot0 se corrompa) + U-Boot instalador `ums` carga en RAM y expone toda la eMMC; se escribe el backup crudo con verificación. No depende del update.img ni de Windows.

### 0.3 replanteado (de menos a más riesgo)
- 0.3a Solo lectura: volcar la eMMC completa por ums y compararla con `emmc_full_fel.img` por particiones. Resultado = mapa exacto de lo que difiere del estado de fábrica (bootloader_a/b por logo, boot_a recovery, boot_b diag, misc, super etapas, UDISK).
- 0.3b Escritura idempotente de la zona crítica: GPT (LBA 0-33), boot0 (LBA 16/256) y boot_package (LBA 32800) reescritos con el mismo contenido que ya tiene el dispositivo (verificado antes) y releídos por hash. Demuestra que el camino escribe esa zona sin riesgo de datos nuevos.
- 0.3c Script `restore_total.py` (como write_bootlogo.py): escribe `emmc_full_fel.img` completo o por particiones con verificación; opción de conservar UDISK. Documentar tiempo (~5-10 min a USB 2.0).
- 0.3d Opcional: validar offline `update_restore.img` contra el backup partición a partición, como vía de respaldo para Phoenix/USB `auto_update.txt` (solo si u-boot arranca).
- Puerta: cerrar 0.3a-0.3c antes de cualquier cambio de U-Boot/boot0/GPT.

### 0.4 replanteado: disco
- No hacen falta 400 GB. Para compilar solo system/product/system_ext de A12 arm32 low_ram con checkout superficial (`repo --depth=1`, sin Git LFS ni dispositivos que no usamos) bastan unos 110-130 GB entre fuentes y out/. Con 155 GB libres cabe justo.
- Margen fácil sin tocar nada vivo: `firmware/backup_actual` ocupa 15 GB (imagen + chunks duplicados), `firmware/restore_build` 7,8 GB, `actual_extraido` 5 GB, `t08_super` 4,7 GB, `~/.cache` 38 GB. Se borra solo lo que el usuario autorice.
- Alternativa: build en contenedor con el árbol en disco externo o en una partición aparte.

### Bootanimation (2026-11-26)
- Zip generado con los 12 frames de la perra centrados sobre negro 1280x720, JPEG sin comprimir en zip, 5 fps, 1.420.875 B (límite 2.053.843 B, así la FAT de media_data no se toca). Script `make_bootanim_perra.py`; copias en `bootanimation/bootanimation_perra.zip` y previsualización PNG. Los frames fuente son de 384x341 y se amplían (~1,9x), algo suaves. Pendiente de escribir en p23 (media_data) por FEL con confirmación.

## Resultado 0.3a y bootanimation (2026-11-26)
- Gist de probonopd revisado: confirma el mismo T08 OTA (`HY300_T08_OTA_2024-04-19-2028_AndroidPC.rar`, 1,08 GB, mega.nz, sin hash) que ya tenemos; no hay enlace oficial. Nada nuevo que descargar.
- 0.3a HECHO (solo lectura, 944 s): 17 regiones iguales al backup (GPT+boot0+boot_package, env, vendor_boot, vbmeta*, frp, private, dtbo, GPT secundaria) y 10 distintas, todas explicadas (bootloader_a/b logo, boot_a recovery, boot_b diag, super etapas 1-8, misc, metadata, media_data, Reserve0, UDISK). Log `logs/etapa0_3a_diff_emmc_20261126.log`.
- Bootanimation de la perra ESCRITA en media_data (zip de 2.053.843 B exactos con relleno; FAT intacta, 11 bytes de diferencia previos fuera del zip conservados). Log `logs/escritura_bootanim_perra_20261126.log`; `write_bootanim.py restore` vuelve a la de fabrica. Sin ver aun en el equipo.
- 0.3b (reescritura idempotente de GPT/boot0/boot_package, script `etapa0_3b_zona_critica.py`) NO ejecutada: el sistema de permisos la bloqueo; queda pendiente de aprobacion explicita del usuario.

- 0.3b HECHO (2026-11-26, aprobado por el usuario): reescritura idempotente de LBA 0-73727 (GPT, boot0, boot_package) con los bytes del backup; antes y despues sha256 694cfb3b... identico. Log `logs/etapa0_3b_zona_critica_20261126.log`. Queda 0.3c (restore_total.py) y 0.4.

## 0.3c y 0.4 (2026-11-26)
- Logo y bootanimation de la perra CONFIRMADOS por el usuario en el equipo (arranque normal tras el 0.3b: ADB vuelve, USB 1f3a:1001).
- 0.3c preparado: `tools/restore_build_scripts/restore_total.py` (simulacion por defecto; `--parts`, `--todo`, `--escribir`). Compara por bloques de 4 MiB contra `emmc_full_fel.img` y solo reescribe lo que difiere, con verificacion. Excluye por defecto UDISK, metadata, private y la zona critica. Solo comprobada la sintaxis; sin ejecutar (el equipo ya esta arrancado). Restaurar boot_a quita el recovery propio; restaurar super deja Android 11 de fabrica.
- 0.4 candidatos a borrar (nada borrado, requiere autorizacion): `firmware/backup_actual/chunks` 7,3 GB (duplicado de emmc_full.img, verificar antes), `firmware/restore_build/{pkg_restore,t08_pkg}` 5,3 GB y `update_restore.img` 2,7 GB (regenerables con los scripts), `firmware/etapa1-5,7` 1,2 GB cada una (conservar 6 y 8: el parche de la 8 es contra la 6), `firmware/actual_extraido` 5 GB, `firmware/t08_super` 4,7 GB, `firmware/t08_apks` 1,7 GB. Total proyecto ~35-40 GB sin perder nada irreproducible. Fuera del proyecto: `~/.cache` 38 GB (nvidia 12, eden 9, longshot 6).

- 0.4 EJECUTADO (2026-11-26, aprobado): comprobado antes que los 30 chunks reconstruyen emmc_full.img (sha256 20af79bf... igual). Borrados: backup_actual/chunks, restore_build/{pkg_restore,t08_pkg,update_restore.img,work}, actual_extraido, t08_super, t08_apks y los .img de etapa1-5 y 7 (se conservan sus parche_super.bin; etapa6 y etapa8 intactas). Se conservan los dos backups completos y firmware/original (T08). Disco libre 142 GB -> 156 GB (la liberacion real fue menor que la estimada con du, ~14 GB, por ficheros dispersos). Regenerables: extracciones con dd desde el backup (GPT en Mapa de particiones), t08 desde firmware/original.

## Consola UART (2026-11-26)
- El usuario no tiene adaptador UART: se omite.
- Documentado en repos: YuujiLab (HY300 Pro) pads TX/RX junto al SoC y disipador, 3,3 V, 115200 8N1, GND en la carcasa del USB/HDMI; foto `tools/refs_h713/YuujiLab_HY300-H713-Research/Hardware/marked_uart_pads.jpg`. shift/sun50iw12p1-research no tiene pinout identificado. No comprobado en nuestra placa.
- Sin UART hay consola USB ACM en el U-Boot de well0nez (CONFIG_USB_FUNCTION_ACM y CONSOLE_MUX activos en h713_probe; en H713 stdin=serial por defecto, hay que ejecutar `acm_mode` desde bootcmd/preboot). Solo sirve si U-Boot llega a iniciar DRAM y USB. No probado. El probe del 2026-11-24 no mostro ttyACM porque no cambiaba a ACM (inferencia).
- El kernel de fabrica no tiene CONFIG_PSTORE.
- Recomendacion (pendiente de decision del usuario): aplazar la Etapa 2 y hacer Android 12 con el U-Boot de fabrica (ya arranca super/boot modificados); U-Boot nuevo despues, probando la consola ACM solo en RAM.

## Veredicto Etapa 2 (2026-11-26): NO VIABLE para Android
- El U-Boot de well0nez (el unico para H713 que tenemos) esta hecho para Linux mainline: su README dice que instalarlo sustituye el Android del proyector.
- No arranca Android por si mismo: para volver a Android encadena el boot0 de fabrica (LBA 0x100) y su U-Boot (`board/sunxi/h713_vendor_chain.c`). Es decir, Android seguiria arrancando con el U-Boot de fabrica, pero con nuestro SPL ocupando LBA 0x10: mas riesgo y ninguna ganancia.
- Es AArch64 con su propio BL31; el Android de fabrica usa kernel ARM32 con BL31/OP-TEE y firmware de pantalla que carga el U-Boot de fabrica. Hacer que arranque Android directamente seria un port de investigacion (no evaluado en el equipo; conclusion de lectura de fuentes). `.config` del probe: LIBAVB y CMD_ABOOTIMG desactivados.
- Decision (criterio del usuario: si no es viable, continuar): Etapa 2 cerrada; se conserva el U-Boot de fabrica; se pasa a la Etapa 3.

## Etapa 3 iniciada (2026-11-26)
- Contenedor podman `hy300-aosp12` (Ubuntu 20.04): `tools/aosp12_build/{Containerfile,sync.sh}`.
- Fuentes: AOSP `android-12.1.0_r27` (12L), checkout superficial en `aosp12/`, grupos sin darwin/mips. Guardia: se detiene con menos de 50 GB libres. Log `logs/aosp12_sync_20261126.log`.
- /home es btrfs con zstd:1, lo que reduce el espacio real de las fuentes. 156 GB libres al empezar.
- Sugerencia antes de compilar: probar en el equipo un GSI oficial de Google arm32 de Android 12 para validar que el vendor level 5 arranca (no incluye los parches de Allwinner).

## Etapa 3: descarga completa y primera compilacion (2026-11-26)

- Sync de `android-12.1.0_r27` terminado sin errores (`logs/aosp12_sync_20261126.log`). `aosp12/` ocupa 88 GB (23 GB son `.repo`); quedaban ~95 GB libres.
- GSI oficial de 32 bits: la pagina de Google (developer.android.com/topic/generic-system-image/releases) solo lista ARM64 y x86_64, segun busqueda web del 2026-11-26. Las comunitarias (TrebleDroid/phhusson, arm32_binder64) son binarios de terceros y no se han descargado.
- En su lugar se compila desde fuente `aosp_arm-userdebug` (el objetivo GSI de AOSP: userspace ARM32, binder64, snapshot VNDK 30 incluido). Script `tools/aosp12_build/build.sh`, contenedor sin red, `-j6`, se detiene si quedan menos de 15 GB.
- Log: `logs/aosp12_build_base_20261126.log`. Resultado esperado: `aosp12/out/target/product/generic/system.img`.
- No se ha escrito nada en el proyector. Probar la imagen en `super` requerira confirmacion.

## Etapa 3: imagen base compilada y comprobaciones en PC (2026-11-26)

- `aosp_arm-userdebug` compilada sin errores (android-12.1.0_r27, API 32, armeabi-v7a, VNDK 28-31, 1,27 GB). Copia sin cambios: `aosp12/out/target/product/generic/system_base.img`; la de prueba (`system.img`) anade `hy300_diag.rc/.sh`, que vuelca dmesg/logcat en `/metadata/hy300diag` (`tools/aosp12_build/build_diag.sh`).
- SELinux: la politica nueva compila con la del vendor de fabrica (secilc, mapping 30.0 + compat, rc=0).
- VINTF (checkvintf): INCOMPATIBLE formal, esperable en una GSI: HAL propias `tvserver` y `display.config` no declaradas, DRM 1.0 obsoleto, kernel (NFS_FS, CHACHA20POLY1305, solo lista las primeras) y falta `product/etc/vintf` en el PC. A mi juicio ninguna impide arrancar; sin probar en el equipo.
- `ro.apex.updatable=false` en vendor: la GSI trae APEX aplanados en system_ext. `skip_mount.cfg` hace que no monte /oem, /product ni /system_ext de fabrica.
- Plan de prueba reversible `tools/restore_build_scripts/a12_prueba.py`: system A12 en la zona *-cow + hueco de super (sector 2708992), solo cambian los metadatos LP del slot 0; system/vendor/product de A11 intactos. Respalda antes super_lp, super_hueco, misc, metadata, media_data, Reserve0, frp y UDISK; borra userdata y metadata; `restaurar` devuelve todo. `simular` en PC: OK (lpdump + lpunpack identico).
- PENDIENTE de confirmacion del usuario: nada escrito en el proyector.

## Etapa 3: primera prueba de arranque en el proyector (2026-11-26)

Ejecutada con `a12_prueba.py`: `respaldo` (727 s) -> `aplicar` (322 s) -> arranque -> `logs`. Respaldo en `firmware/a12_test/respaldo/`, logs en `firmware/a12_test/logs_1795703118/`.

Resultado: se queda en el bootlogo (no pasa a la animacion). Android 12 arranca nucleo, init, apexd, logd, adbd y HAL graficos. Android 11 sigue intacto en super; falta restaurar al terminar la prueba.

Causas encontradas (las dos son cosas que el Android 11 de fabrica hace fuera del vendor):

1. `/data` sin montar. El fstab del vendor usa `by-name/userdata`, pero la particion GPT se llama `UDISK`; el init de Allwinner crea ese enlace y el de AOSP no (`mount_all --late` espero 20 s). Efecto: zygote, netd y gatekeeperd reinician.
2. Falta la carpeta `/Reserve0` en la raiz de la imagen. El montaje es `formattable`, asi que falla en silencio. `libmips.so` no puede leer `/Reserve0/panel_config.ini` (ProjectID 52), el puntero PanelSetting queda nulo y `tvserver` cae con SIGSEGV en `load_data`. `hwcomposer` espera a `ITvServer`, `surfaceflinger` espera al composer y no hay `bootanim`.

Correcciones (en `tools/aosp12_build/`): `hy300/hy300.rc` (enlace userdata), `build_diag.sh` crea `/Reserve0` en la raiz y `system/sepolicy/private/file_contexts` la etiqueta como `vfat`; en la imagen de prueba ademas USB en modo dispositivo (`persist.sys.usb0device=1`), clave ADB del PC y mas datos de diagnostico (mounts, by-name, primer dmesg). Para la ROM final: `BOARD_ROOT_EXTRA_FOLDERS := Reserve0`.

Particion `Reserve0` del proyector comprobada: identica al respaldo. Pendiente de revisar: aviso del linker `libUtility.so` -> `/system/lib/libcutils.so` fuera del namespace vndk; `/oem` (media_data).

Reintento: nuevo modo `a12_prueba.py reintentar` (reescribe system A12, misc/metadata/inicio de UDISK; conserva el respaldo para `restaurar`). Necesita confirmacion.

Imagen corregida lista (2026-11-26): `firmware/a12_test/system_a12_v2.img` (= `system.img` de la salida, 1272664064 B, sha256 `0a61fe05...651b4`), `logs/aosp12_build_diag4_20261126.log`. Comprobado en PC: `/Reserve0` presente y etiquetada, ficheros anadidos identicos, `e2fsck` limpio, `simular` OK. Dos intentos de empaquetado fallaron antes (etiqueta ausente; copia suelta de `file_contexts.bin` en la raiz), ambos resueltos en `build_diag.sh`. PENDIENTE de confirmacion: `a12_prueba.py reintentar`; el proyector sigue en FEL/ums con la primera prueba escrita.


## Etapa 3: reintento con la imagen corregida (2026-11-26)

- `a12_prueba.py reintentar` escrito y verificado (`logs/a12_reintentar_20261126.log`), imagen `firmware/a12_test/system_a12_v2.img`.
- **Android 12 arranca**: `sys.boot_completed=1` a los 54 s, `/data`, `/metadata` y `/Reserve0` montados, zygote, surfaceflinger, tvserver y netd estables, ADB autorizado.
- Diagnostico por ADB (solo lectura): `firmware/a12_test/adb_boot2/`.

### Problema nuevo: SystemUI en bucle al despertar la pantalla
- El vendor declara el equipo como TV (`vendor/etc/permissions/tv_core_hardware.xml`), asi que SystemUI carga la barra de TV (`values-television`, `TvStatusBar`).
- La base de prueba es de telefono (`aosp_arm`) y mantiene `KeyguardService`: al despertar, `StatusBarKeyguardViewManager.onStartedWakingUp` usa la barra de telefono, que no existe (NullPointerException, 62 reinicios entre el segundo ~48 y el ~118).
- El bucle paro cuando la pantalla se apago por inactividad (60 s por defecto).
- Arreglo para la ROM: compilar sobre el producto TV de Google (`device/google/atv/products/aosp_tv_arm.mk`, que desactiva `KeyguardService`) con sus valores de poca memoria.

### Estado del hardware en esta prueba
- Bluetooth encendido sin fallos; salida de audio creada; HAL de entradas TV expone 7 conexiones (3 HDMI en la lista, solo 1 existe fisicamente).
- Mando: aparecen `sunxi-ir` y `sunxi-ir-vendor` (sin probar). WiFi apagado de fabrica en la GSI (sin probar).
- `/oem` (media_data) no aparece montado. Memoria disponible ~456 MB; CPU 49 C, GPU 53 C.

### Etapa 3: ajustes temporales, mando y pantalla sin imagen (2026-11-26)

- Bucle de SystemUI parado con `pm disable .../.keyguard.KeyguardService` + reinicio de interfaz (persiste en /data). Pantalla siempre encendida (`stayon`, temporal).
- Mando: A12 rechaza `sunxi-ir*.kl` del vendor (etiquetas propias de Allwinner). Copias corregidas en `tools/aosp12_build/hy300/keylayout/`, montadas en memoria; inicio y atras confirmados. Se pierde al reiniciar.
- Abierto: Android compone el escritorio (60 Hz, retroiluminacion 100) pero no se proyecta nada.
  - Primer arranque: `sunxihwc: blank: TV303_OSD3 blankCtrl = 1` 12 ms despues de acabar la animacion; sin desbloqueo hasta el reinicio de interfaz 10 min despues.
  - Segundo reinicio de interfaz: fallo IOMMU `TVD_MBUS invalid address 0x240f000` al reiniciar el compositor.
  - `ERR: reset vsync delay reg` (ge2d_dev.ko, `tgd_put_plane_info`) salta si un valor calculado supera 1080; no parece fatal.
  - Hipotesis sin confirmar. Siguiente prueba: reinicio completo observando la pantalla.

- Reinicio limpio (aprobado): hay imagen. Secuencia vista: bootlogo, animacion de Android, pantalla verdosa y escritorio superpuesto. La captura interna de Android sale con colores correctos. No hubo `blankCtrl = 1`; el negro anterior probablemente venia del reposo o de reiniciar la interfaz (sin confirmar).
- Mando: se puede releer el mapa sin reiniciar la interfaz recreando `/dev/input/event2` y `event6` (`ln` + `rm` + `ln`).
- Animacion de la perra: no sale porque /oem (media_data) no se monta en A12; en la ROM va incluida en el sistema.
- Abierto: tono verdoso.

### Etapa 3: cambio de base a Android TV 12 (2026-11-26)

- Decisión (aprobada): la ROM se compila sobre `aosp_tv_arm` y no sobre `aosp_arm`. El vendor es de TV; la base de teléfono fue una elección equivocada para la primera prueba.
- Borrada la compilación de teléfono. Se conservan `firmware/a12_test/system_a12_v2.img` (la que está en el equipo), el respaldo de A11 y los intermedios compartidos.
- Script: `tools/aosp12_build/build_tv.sh`; ajustes: `tools/aosp12_build/hy300/hy300_extra.mk` (perfil de poca memoria de TV, `hy300.rc`, mapas del mando en `system/product`, animación de la perra).
- Intento 1 fallido: la base TV limita qué archivos puede tener `system`; se declaran permitidos los del perfil de poca memoria y `hy300.rc` (log `logs/aosp12_build_tv_20261126_intento1.log`).
- Tono verdoso: la captura interna no tiene verde ni transparencias y HWC compone una sola capa de interfaz encima del plano de vídeo (`DecoderDisplay Enable 1`). El verde se añade después de Android; causa sin confirmar. Falta foto de la proyección y comparar con A11.


### Android 12 TV con trapecio (2026-11-26)

**Compilada, sin escribir en el proyector.** Imagen: `firmware/a12_test/system_a12tv_trapecio.img`, 968 589 312 bytes (maximo 1 297 350 656), sha256 `9fba0e94638f9f6fbeffcefe8fe2b228d1f384ee4e3c28fb4c310cc6798ad6b9`. `a12_prueba.py simular`: OK.

**Formula sacada de Android 11** (desensamblado de `libsurfaceflinger.so`): `persist.display.keystone_{ltx,lty,rtx,rty,lbx,lby,rbx,rby}` = cuanto se mete cada esquina hacia dentro, en milesimas del ancho (x) o del alto (y). SF lee `atof x 0.001`; al guardar multiplica por 1000.

**Parche propio** `tools/aosp12_build/patches/frameworks_native-keystone.patch` (lo aplica `build_tv.sh`):
- SurfaceFlinger relee las propiedades cuando cambia alguna y solo las aplica a la pantalla principal.
- Con trapecio activo, las capas se componen por GPU (salvo sideband y contenido protegido).
- SkiaGL deforma la salida con una homografia; fuera del cuadrilatero queda negro.

**Prueba en el equipo (pendiente):**
```
setprop persist.display.keystone_ltx 100
service call SurfaceFlinger 1004
```
Las capturas de pantalla no muestran el trapecio: hay que mirar la proyeccion.

**Sin cubrir:** trapecio automatico por acelerometro, aplicacion de ajuste en pantalla, deformacion de la entrada HDMI, rendimiento con video 1080p (ahora pasa por GPU).

**Fallo corregido en la compilacion:** pedir el objetivo `file_contexts.bin` dejaba `root/file_contexts.bin` y `mkuserimg` fallaba.

## Android 12 TV instalado en el equipo (2026-11-26)

- Escrito por FEL con `a12_prueba.py reintentar`: system escrita y releída, metadata y UDISK a cero, LP releído. `RESULTADO: OK` (234 s).
- Arranca: `boot_completed=1` unos 18 s después de aparecer ADB. Sin cuelgues ni `FATAL` en logcat.
- Correcto en la comprobación por ADB: mando (`sunxi-ir*.kl` de product), tvserver, hwcomposer, audio, Bluetooth encendido, `/Reserve0` montado, nodos del motor presentes.
- Memoria disponible ~400 MB tras el arranque; CPU 45-48 °C, GPU 47-52 °C en el primer minuto.
- Pendiente: confirmar la proyección, trapecio, WiFi (apagado por defecto), audio, HDMI, motor, USB, reposo.
- Limpieza para la ROM: lanzador de ejemplo y paquetes de emulador (`com.android.emulator.multidisplay`, `networkstack.tethering.emulator`).
- Registros: `logs/a12tv_instalacion_20261126.log`, `logs/a12tv_primer_arranque_20261126.log`, `logs/a12tv_estado_20261126/`.

### Confirmación visual y banda verde (2026-11-26)

- Visto en la proyección: perra en bootlogo y bootanimation, pantalla de inicio de Android 12 TV y mando correcto.
- Foto del usuario ajustada contra la captura interna (homografía con 6 puntos, error ~2 px): la banda verde del borde izquierdo queda **fuera** del marco 1280×720 que dibuja Android.
- `panel_config.ini`: panel 1280×720; SurfaceFlinger usa 1280×720 sin márgenes. Origen por debajo de Android (display, panel u óptica), sin confirmar.
- Prueba pendiente: encoger la imagen con el trapecio (8 valores a 100) y ver si la banda se queda en su sitio.
- Evidencia: `logs/a12tv_estado_20261126/foto_marco_captura.jpg`, `pantalla.txt`.

### Prueba del trapecio en el equipo (2026-11-26)

- **Funciona:** con los 8 valores a 100 la imagen se proyecta al 80 %, centrada y con negro alrededor. Repintado con `input keyevent` (`service call SurfaceFlinger 1004` da denegado como shell). Valores devueltos a 0.
- **Banda verde:** en la foto queda entre x ≈ −50 y −2 en coordenadas del panel, justo fuera de su borde izquierdo (~4 % del ancho), y no se mueve con el trapecio. Según el usuario no se veía en Android 11.
- La composición por GPU aparece también con valores 0, así que no sirve como prueba de que el trapecio esté activo.
- Siguiente: comprobar si la banda aparece ya durante el bootlogo (antes de Android).
- Evidencia: `logs/a12tv_estado_20261126/foto_trapecio_marco.jpg`, `logs/a12tv_prueba_trapecio_20261126.log`.


## Android 12 TV: investigación de la banda verde (2026-11-26)

**Estado: causa probable, sin confirmar. Nada cambiado en el equipo.**

Comprobado:
- El compositor coloca la interfaz en `0,0 1280x720` (`dumpsys SurfaceFlinger`).
- `/Reserve0/panel_config.ini` es igual al de vendor y a los respaldos.
- `ge2d_drv_probe 01 69` sale igual en arranques de Android 11.
- En `services.jar`/`framework.jar` de Android 11 no encontré ninguna llamada de arranque que explique el centrado (no se revisaron todos los jars de Allwinner).
- No existe `/dev/mem`: los registros de pantalla no se leen desde Android.

Hipótesis: la franja es el borde izquierdo del panel, donde asoma el plano de vídeo vacío (YUV a cero = verde) porque la capa de la interfaz sale unas 48 columnas a la derecha; se cortaría el mismo ancho por la derecha. Esto **corrige** la nota anterior de que la banda caía fuera del panel.

Referencia: el port de Linux `minpeter/allwinner-h713-linux` documenta una franja igual (2 px en HY300PRO-G-EU, depende del arranque; registros `0x051C01A8` frente a `0x051C0180`). Su apaño es un cuadro negro en el plano de vídeo. Es una analogía, no una prueba en nuestro equipo.

Siguiente prueba: reiniciar y comparar lado y anchura. Registros en `logs/a12tv_estado_20261126/`.


### Banda verde: reinicio y prueba del plano de vídeo (2026-11-26)

- Reinicio 17:44: la banda vuelve igual, desde la bootanimation, solo a la izquierda mirando la imagen de frente. Estado software sin cambios (`logs/a12tv_reinicio_20261126/`).
- Plano de vídeo apagado con `tools/diag/decd_plano 0` (ioctl DEC_ENABLE, con permiso): `Enabled:0`, **la banda se ve igual**. Encendido de nuevo, herramienta borrada, `adb root` desactivado (`logs/a12tv_plano_video_20261126/`).
- Conclusión: tener el plano encendido no es lo que crea la banda. No descarta que la interfaz salga desplazada: según las notas de referencia, con el plano apagado el hueco sigue verde.
- El kernel de fábrica trae `sunxi_dump` (`/sys/class/sunxi_dump/dump`): permite leer registros con root.
- Siguiente (pendiente de permiso): `tools/diag/leer_ventanas.sh`, comparar `0x051C01A8` (ventana de la interfaz) con `0x051C0180` (ventana de imagen); valor bueno de referencia `0x00300530`.


## Banda verde: registros y comparación con Android 11 (2026-11-26)

Registros leídos en Android 12 TV (`tools/diag/leer_ventanas.sh`, log `logs/a12tv_registros_20261126/ventanas.log`):

| Registro | Valor | Horizontal |
| --- | --- | --- |
| `0x051C0180` | `0x00200520` | 32 a 1312 (ventana de imagen) |
| `0x051C0194` | `0x00300530` | 48 a 1328 |
| `0x051C01A8` | `0x00500000` | la interfaz empieza en 80 |
| `0x0528008C` | `0x20` | X de la capa = 32 |

- **Medido:** la interfaz empieza 48 puntos a la derecha de la ventana de imagen. La banda sería ese hueco (inferido).
- Android 11 carga archivos `*.prop` desde `media_data` (`/oem`); por eso mostraba fechas 20240716 con un `vendor` de 20250117 (el mismo). No contienen ajustes de posición.
- Android 11 tiene `persist.sys.zoom.value` y `persist.vendor.overscan.main` (87, y 84 tras mover el trapecio); Android 12 TV no. Efecto sobre la banda sin comprobar.
- Sin lecturas de registros en Android 11: no se sabe si alinea las capas o solo pinta negro el hueco.
- Detalle: `logs/a12tv_comparacion_a11_20261126.log`.


### Resultado de la lectura en Android 11 (2026-11-26)

- Confirmado por el usuario: en Android 11 **no** se ve la banda verde.
- Registros (A11 / A12 TV): `0x051C0180` imagen 31..1311 / 32..1312; `0x0528008C` X de capa 16 / 32. `0x051C01A8` cambió entre dos arranques de A11 (65 y 63), así que no sirve como posición fija.
- SurfaceFlinger: la interfaz va en OSD 0 (A11) y en OSD 1 (A12 TV). El driver `ge2d_dev.ko` suma 16 a X en el plano 1; relación sin verificar.
- `/Reserve0/panel_config.ini` es el mismo en las dos.
- Diferencia en el arranque del chip de vídeo (MIPS): `libmips` pide a `/dev/decd` la dirección de su memoria. A11 recibe `0x200000` (2 arranques); Android 12 recibe `0x0` en los arranques guardados.
- **Hipótesis sin probar:** esa dirección 0 causa la banda. Prueba prevista en A12 TV, solo en memoria y sin flashear: ocupar la dirección 0 y reiniciar `tvserver`.

Registros: `logs/a11_lectura_registros_20261126.log`.


## 2026-11-26 - Banda verde: estudio de la recarga del chip MIPS en caliente

Solo lectura de copias en el PC; **nada ejecutado todavía en el equipo**.

- Reiniciar `tvserver` no recarga el chip: `startSvp` solo carga el firmware si `sys.svp_status` != "1" (corrige la explicación anterior basada en `svp_load`).
- Apagar la pantalla en Android hace que `hwcomposer.ares` llame a `tvserver` (suspender), que apaga el chip y cierra el canal `cpu_comm`; al encenderla lo recarga y pide a `decd` una dirección nueva.
- El fabricante prueba ese mismo ciclo con `bin/suspend-test.sh` (wake_lock + `svp-suspend`).
- Prueba propuesta, pendiente de permiso: wake_lock, `input keyevent 223`, `input keyevent 224`, leer registros y mirar la banda. Todo en memoria.
- Límite: si la banda desaparece, no basta para probar que la causa sea la dirección 0, porque se recarga todo el chip.
- Detalle: `logs/a12tv_decd_analisis_20261126.log`, punto 7.

### Resultado de la prueba (2026-11-26, 19:47)

- Apagar y encender la pantalla recargó el chip: la dirección pasó de `0x0` a `0x02400000`. Sin caídas.
- **La banda verde sigue** y los registros de posición no cambiaron: la dirección `0` queda prácticamente descartada.
- Observado en el techo: al apagar desaparece primero el escritorio y después una **pantalla verde de detrás**; queda negro y vuelve igual.
- Siguiente vía, sin probar: quién pinta esa capa verde y por qué la interfaz no cubre el borde izquierdo (quizá Android 11 tiene el mismo desplazamiento sobre fondo negro).
- Registros: `logs/a12tv_pantalla_offon_20261126/`.


## 2026-11-26 — Banda verde en Android 12 TV: causa probable

- Descartado: reinicio, plano de vídeo apagado, fichero de panel, reinicio de tvserver y dirección 0 del chip MIPS (apagar/encender pantalla lo recargó y la banda siguió). La capa verde de detrás llena toda la imagen.
- **Android 11** entrega el escritorio en YUV (formato 0x201): su SurfaceFlinger convierte RGB→YUV y el compositor del fabricante (`hwcomposer.ares.so`, el mismo en ambos) lo manda por el **plano de vídeo** (`/dev/decd` → chip MIPS).
- **Android 12 TV** lo entrega en RGBA: va por el **plano gráfico** (OSD 1), que no cubre unos 48 px a la izquierda.
- El compositor también usa el camino de vídeo con RGB de 24 bits; el controlador de vídeo lo admite. Nunca visto funcionando en este equipo.
- Corrige una nota anterior: en Android 11 la interfaz **no** va por OSD 0.
- **Sin probar** que cambiar de camino quite la banda.
- Prueba preparada: parche de SurfaceFlinger activable con `debug.hy300.fb_format=3`. Alternativa si falla: portar la conversión a YUV de Android 11.
- Detalle: `logs/a12tv_decd_analisis_20261126.log` (puntos 9-11).

- **Prueba RGB de 24 bits (en memoria):** el escritorio pasó al plano de vídeo, pero no se proyectó nada. `adb reboot` lo deshizo. Falta un control: reiniciar la interfaz con el componente original, para separar el efecto del formato del efecto del reinicio.
- **Control:** reiniciar la interfaz con el componente original también deja la pantalla en negro (con la banda verde). El reinicio a mitad de sesión apaga la salida, así que la prueba RGB no demuestra nada. Siguiente: apagar y encender la pantalla tras el reinicio.

### Banda verde: RGB_888 con ciclo de pantalla (2026-11-26, 20:08-20:12)

- Paso 1 (binario original): reiniciar SurfaceFlinger + apagar/encender pantalla recupera el escritorio, con la banda verde. El método sirve.
- Paso 2 (RGB_888 en memoria): el camino de vídeo se activa, pero la interfaz se atasca 3 s después de encender (la señal de la GPU no llega, SurfaceFlinger deja de responder) y no se recupera sola. `adb reboot` lo deshace.
- Diferencia encontrada: Android 11 usa **6** búferes de pantalla y Android 12 TV solo **2**.
- Hipótesis sin verificar: interbloqueo por falta de búferes en el camino de vídeo.
- Siguiente prueba (pendiente de permiso): repetir con `tools/diag/probar_rgb888.sh BIN LOG 6` y `tools/diag/ciclo_pantalla.sh`.

### Banda verde: arranque sin banda (2026-11-26, 20:18-20:21)

- Tras `adb reboot`, Android 12 TV salió **sin banda verde** con el programa de pantalla original y 2 búferes (confirmado mirando el techo).
- Los registros de pantalla leídos (3 bloques) son iguales a los de un arranque con banda, salvo contadores. La dirección 0 del chip de vídeo queda descartada.
- Hipótesis sin verificar: la franja izquierda sigue sin cubrir, pero detrás hay negro en lugar de verde. Pendiente mirar el borde izquierdo.
- La prueba con 6 búferes queda aplazada.

### Banda verde: prueba con 6 búferes (2026-11-26, 20:23)

- La franja izquierda seguía en el arranque limpio, pero en negro en lugar de verde.
- Con RGB_888 y 6 búferes el camino de vídeo **ya no se atasca**: la interfaz responde tras apagar y encender la pantalla.
- Proyectado se ve ilegible: negro, una banda de píxeles de lado a lado y unos iconos redondos. La captura de Android es correcta.
- Causa probable (sin verificar): el chip de vídeo interpreta mal el formato RGB_888 que le llega.
- Siguiente paso recomendado: que SurfaceFlinger de Android 12 TV convierta a YUV (0x201), como Android 11, manteniendo 6 búferes.

### 2026-11-26 20:37 - Banda verde: conversión del escritorio a YUV (compilada, sin probar)

- Android 12 TV puede ahora entregar el escritorio en YUV `0x201`, como Android 11, para que `hwcomposer` lo mande por el plano de vídeo. Se activa con `debug.hy300.fb_format=513`; sin la propiedad no cambia nada.
- Funcionamiento: todo se compone en la GPU sobre una imagen RGBA intermedia y se convierte con `GL_EXT_YUV_target` (BT.709, igual que Android 11). Las pantallas virtuales siguen en RGBA.
- Parche: `tools/aosp12_build/patches/frameworks_native-yuv.patch`. Binario: `firmware/a12_test/surfaceflinger/surfaceflinger.yuv`. Compilación correcta.
- Siguiente: prueba en memoria con `tools/diag/probar_yuv.sh` (6 búferes) y ciclo de pantalla. Se deshace reiniciando.
- Pendiente de comprobar: que quite la banda; coste en fluidez y temperatura de la pasada extra.

### 2026-11-26 21:10 - Banda verde RESUELTA (prueba en memoria)

- Con el escritorio en YUV y 6 búferes: escritorio visible, **sin banda verde**, colores correctos y mando funcionando (confirmado en el techo).
- Causa: Android 12 TV entregaba el escritorio como gráfico RGBA; el plano gráfico no cubre el borde izquierdo. Android 11 usa el plano de vídeo.
- En marcha: imagen nueva con el ajuste fijo (`hy300_extra.mk`). Falta flashearla.
- Sin probar todavía: trapecio con este SurfaceFlinger, reproducción de vídeo, temperatura bajo carga.

### 2026-11-26 21:34 - Banda verde cerrada (imagen flasheada)

- Flasheada `firmware/a12_test/system_a12tv_yuv.img` por FEL (`a12_prueba.py reintentar`), escritura verificada.
- Primer arranque correcto: escritorio sin banda y mando funcionando. 6 búferes en formato `0x201`, sin errores en el registro.
- En reposo, ~1 min tras arrancar: CPU 51 °C, GPU 51 °C, 381 MB de RAM disponible.
- Trapecio manual comprobado con este SurfaceFlinger (en la prueba previa en memoria).
- Siguiente: WiFi y Bluetooth, audio, entrada HDMI, USB, enfoque, trapecio automático, vídeo y temperatura bajo carga.


## Android 12 TV flasheado: WiFi y Bluetooth (2026-11-26)

- WiFi **funciona**: 5 GHz, enlace 200 Mbps (máx. 433), señal -37 dBm, 0 % de pérdida hacia router e internet, hora sincronizada. Velocidad real sin medir.
- Bluetooth encendido, sin caídas, perfiles de audio y mando activos. **Emparejamiento sin probar.**
- Temperatura en reposo a los 10–12 min: ~62 °C (Android 11: ~61 °C).
- Pendiente para la próxima imagen: nombre del equipo (ahora `adt3` / `ADT-3`, `characteristics=emulator`), idioma `es-ES`, zona `Europe/Madrid`, país WiFi `ES` (ahora US).
- Registros: `logs/a12tv_wifi_20261126/`.


### Ajustes por defecto preparados (2026-11-26)

- En `tools/aosp12_build/hy300/product.prop` y `build_tv.sh`: modelo `HY300 Pro`, tipo `tv`, `es-ES`, `Europe/Madrid`, país WiFi `ES`.
- Comprobado en el PC generando `product/etc/build.prop`. **Imagen sin compilar ni flashear.**
- Bluetooth: **sin confirmar**; los registros no muestran emparejamiento ni conexión.


### Bluetooth y audio en Android 12 TV (2026-11-26)

- Tras reiniciar, los LP5 emparejan y conectan (SBC 44,1 kHz).
- Fallo nuevo: al conectarlos, el servicio de audio de fábrica cae en bucle (cada ~5 s, hasta reiniciar). Causa: `audio.primary.ares.so` no tiene `get_audio_port` y `android.hardware.audio@6.0-impl.so` la llama sin comprobarlo.
- Corrección preparada en el PC: parche `frameworks_av-audio.patch` y propiedad `ro.hy300.audio.no_get_audio_port=true`; biblioteca compilada.
- Pendiente: prueba en memoria (`tools/diag/probar_audio.sh`) con permiso; parche de Bluetooth (`btm_inq.cc`) sin aprobar.
- Detalle: `logs/a12tv_bt_20261126/RESUMEN_audio.md`.

## Decodificación de medios en Android 12 TV (2026-11-26)

- **Audio (prueba en memoria):** con la `libaudiohal@6.0` parcheada, 0 caídas, también con los LP5 conectados. Falta compilarlo en la imagen y oír sonido real.
- **Fallo nuevo:** no se decodifica nada desde el arranque (sonidos de menú mudos, Ajustes se cuelga al activar *System sounds*; el vídeo usaría la misma ruta).
- **Causa:** `/vendor/lib/libVE.so` verifica una firma dentro de `/system/lib/libadecoder.so`. Android 11 la tiene (`Digests match`); Android 12 TV no (`ve decrypt audio lib failed`) y el siguiente decodificador se queda colgado.
- **Corrección en el PC:** `build_tv.sh` copia la librería de la system de fábrica del propio equipo (`tools/aosp12_build/hy300/blobs/`).
- **Pendiente:** prueba en memoria `tools/diag/probar_video.sh`; compilar y flashear (borra datos, pedir permiso).
- Faltan además `fsck.exfat` y `ntfs-3g.probe` de fábrica: revisar al probar el USB.
- Registros: `logs/a12tv_video_20261126/`.

### Resultado de la prueba de vídeo (2026-11-26, en memoria)

- Con `libadecoder.so`: `Digests match`, H.264 720p por el decodificador de hardware, 150 fotogramas a 83 fps, sin cierres. Causa confirmada.
- Segundo fallo: los `.ogg` decodifican solo a veces (5 de 28); la cabecera llega vacía a `c2.android.vorbis.decoder`.
- Hipótesis sin confirmar: búferes ION sacados de la reserva CMA y sin caché. Prueba preparada: `tools/diag/probar_ion.sh` (pendiente de permiso).

## 2026-11-26 (noche) - .ogg intermitente en Android 12 TV: prueba ION no válida y nueva hipótesis

- `probar_ion.sh` ejecutada: 7/35 sin cambios, 2/35 con `heapmask=1`, 2/35 con `heapmask=1` y `flags=1`.
- La prueba **no sirve para confirmar ni descartar**: esas propiedades solo las lee el servicio `swcodec`. El cliente usa su propio almacén Codec2 y reserva ION sin caché (`flags=0`) siempre (`C2Store.cpp`).
- El fallo depende del ritmo: 2/20 normal, 4-9/20 al frenar el cliente o fijarlo a un núcleo.
- Hipótesis sin confirmar: líneas de caché sin volcar del núcleo caen sobre la cabecera escrita sin caché.
- Preparado en el PC: `tools/diag/ionshim.c` (LD_PRELOAD) y `tools/diag/probar_ion_cache.sh`. Pendiente de permiso.
- Registro: `logs/a12tv_video_20261126/RESUMEN.md`.

## 2026-11-26 (noche) - .ogg intermitente resuelto en prueba

Causa: el programa que envía los datos al decodificador reservaba la memoria ION **sin caché**, y con el núcleo 5.4 de fábrica la cabecera a veces no llegaba bien.

| Prueba (70 decodificaciones por opción) | Sin caché | Con caché |
|---|---|---|
| Caché forzada con `ionshim` | 62 | 70 |
| `libcodec2_vndk` parcheada | 55 | 70 |

- Parche: `tools/aosp12_build/patches/frameworks_av-ion.patch`; `build_tv.sh` lo aplica.
- El mecanismo exacto dentro del núcleo es una deducción.
- Falta compilar la imagen y comprobar los sonidos del menú y la salida real de audio.

## 2026-11-26 (noche) - Imagen Android 12 TV con arreglos de hardware (sin flashear)

- `firmware/a12_test/system_a12tv_hw.img`, sha256 `179f6a61be3df3bc4674eba17555a4b2188c4314c8b5789a1da6f37b252c4dc8`.
- Incluye: audio con LP5, `libadecoder.so` (vídeo), memoria ION con caché (`.ogg`), parche Bluetooth (sin probar) y ajustes por defecto (HY300 Pro, TV, español, Madrid, WiFi ES).
- Frente a la instalada solo cambian los ficheros previstos; `e2fsck` y `a12_prueba.py simular` correctos.
- Pendiente: flashear (borra datos) y comprobar en el equipo. Registro: `logs/a12tv_imagen_20261126/RESUMEN.md`.


## Android 12 TV: imagen con arreglos de hardware, primer arranque (2026-11-27)

- Flasheada `system_a12tv_hw.img` (sha256 `179f6a61...`) el 2026-11-26. Arranca; modelo HY300 Pro, tipo tv, Europe/Madrid.
- Altavoz: funciona (pitidos de `tools/diag/probar_altavoz.sh` oídos). El HAL enruta al altavoz solo al reproducir.
- Volumen: las curvas del vendor son planas y la intensidad la fija el HAL con `speaker_volume=` / `headphone_volume=` (tabla de 20 pasos en `/vendor/etc/tvconfig/audio_config.ini`). Android 11 lo enviaba en cada paso; Android 12 TV no.
- Arreglo preparado: `frameworks_base-volumen.patch` en AudioService, 20 pasos. **Sin flashear ni probar.**
- Pendiente: clics del menú que no se reproducían, emparejamiento Bluetooth, jack, vídeo, HDMI, USB, enfoque, suspensión, temperatura.
- Detalle: `logs/a12tv_arranque_20261127/RESUMEN.md` en el proyecto.


## Android 12 TV: volumen confirmado, cascos abiertos (2026-11-27)
- `system_a12tv_vol.img` flasheada con `a12_prueba.py actualizar` (datos conservados) y arranca. Sustituye a lo
  dicho antes ("sin flashear ni probar").
- Usuario: altavoz con clics del menú y volumen con el mando, bien.
- Cascos: no se oye nada. Sin aclarar si son los LP5 o de cable.
  - LP5: conectados 2 min; solo recibieron ráfagas cortas de avisos del menú. Falta probar un sonido largo.
  - Cable: el jack no se detecta; en ese caso `headphone_volume` queda en 5 (antes 15, fábrica 8).
- Detalle: `logs/a12tv_volumen_20261127/RESUMEN.md`.
- 2026-11-27, prueba con sonido largo: los **LP5 se oyen**. Falta confirmar si el volumen se nota cambiar y los
  clics del menú. Jack sin probar (no hay cascos de cable). `logs/a12tv_cascos_lp5_20261127/RESUMEN.md`.
- 2026-11-27: **audio cerrado salvo el jack.** Usuario confirma en los LP5 el sonido, el cambio de volumen y los
  clics del menú (a partir del segundo o tercero). Siguiente comprobación: vídeo.

## Video en pantalla en Android 12 TV (2026-11-27)
- Probado H.264 1080p con LP5: el sonido se reproduce (confirmado), **no se ve ningún fotograma**.
- Causa: `libui` de A12 quita el bit 13 del uso al reservar el búfer pero no al importarlo; el gralloc de fábrica reserva comprimido (`0x100000108`) y luego espera lineal (`0x100`).
- Arreglo: `frameworks_native-zvideo.patch` conserva el bit 13 solo en búferes del decodificador.
- Comprobado en el PC ejecutando el cálculo del gralloc de fábrica (`tools/diag/gralloc_emu/`): reproduce el fallo y con el parche coincide, salvo el formato `0x20d`, que falla igual con y sin parche.
- **Imagen compilada:** `firmware/a12_test/system_a12tv_video.img` (`ef0b945c`). Frente a la instalada solo cambian `libui` (y los apex que la llevan) y las fechas. Simulación de flasheo OK.
- **Sin flashear ni probar** (falta ver si el plano de vídeo muestra bien esos búferes).
- Siguiente, con permiso en cada paso: flashear (`actualizar`, conserva datos) y repetir la prueba de vídeo. Vuelta atrás: `system_a12tv_vol.img`.
- Registros: `logs/a12tv_video_20261127/RESUMEN.md`.

- **Flasheada y arrancada (2026-11-27):** datos conservados, escritorio sin banda verde, sin errores gráficos en el registro recién arrancado. Falta repetir la prueba de vídeo.

- **Prueba con el arreglo (09:40):** H.264 1080p30 por hardware reproducido entero (896 fotogramas, 8 perdidos), visible en la captura con colores correctos, compuesto por la GPU. Temperatura 54→59 °C. Falta la confirmación visual en la proyección.

- **RESUELTO:** el usuario confirma la proyección correcta. Segunda pasada: 901 fotogramas, 2 perdidos, 62 °C al terminar, captura correcta. Pendiente: HEVC, VP9, HDR, 4K y vídeos largos.

## 2026-11-27: límites, temperatura, ventilador y pausa
- Panel 1280x720 a 60 Hz; CPU limitada a 1320 MHz por el grado del chip; sin margen real para deslimitar.
- Vídeo de 20 min: `performance` 71,1 °C de media final frente a 72,0 con `schedutil`. Se recomienda dejar `performance`. Detalle: [[Paso 1 - Limitaciones por software (estatico)]].
- Vigilante del ventilador escrito, **sin compilar ni instalar**.
- Pausa para dar descanso al proyector. Estado completo y cómo retomar: [[Estado y pendientes - 2026-11-27]].
