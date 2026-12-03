---
tags: [hy300, recovery, ir, boot_a]
fecha: 2026-11-25
---
# Recovery propio v10 y mando IR

Hub: [[HY300Pro]]. Continúa [[Paso 4 - Recovery, lectura de arranque]]. Detalle técnico en el repo: `logs/recovery_ir_v7_20261125.md`, `logs/recovery_ir_v8_20261125.md`.

## Hallazgo clave: el U-Boot carga todo desde `boot_a`
- Recovery y Android salen de **boot_a**, aunque la lógica A/B elija B. `boot_b` nunca se carga (probado: modificado, a cero, con A inarrancable; siempre el recovery de stock).
- v1-v6 se escribieron en boot_b y nunca se ejecutaron. v6 en boot_a: bucle de reinicio (se reiniciaba a propósito). v7 en boot_a: primer recovery propio que corre ("REBOOT SYSTEM v7").
- No existe partición `recovery`. BCB `boot-recovery` en `misc` entra al recovery; el recovery borra el BCB, así que el siguiente arranque es Android.
- Imagen: boot header v3, `mkbootimg --header_version 3 --os_version 11.0.0 --os_patch_level 2022-02`, ramdisk lz4 -l -9, rellenada a 64 MiB.

## Cadena del mando IR
- `sunxi-ir` (event2) solo emite EV_MSC/MSC_SCAN: `01ff00XX` pulsar, `00ff00XX` soltar.
- `multi_ir` (libmultiir.so, Thumb-2) lee event2 pero **en el recovery no escribe en uinput** (event6 `sunxi-ir-uinput`). Causa sin resolver (no es usuario, ni los .kl; `/proc/sunxi_ir_protocol` da EPERM incluso como root; la lib cae a NEC).
- **Solución**: puente shell `irbridge.sh` (servicio `irbridge`, root) que traduce event2 -> `sendevent /dev/input/event6`.

| Scancode | Tecla Linux | Función |
|---|---|---|
| 03 | 19 | Arriba |
| 02 | 20 | Abajo |
| 0e | 21 | Izquierda |
| 1a | 22 | Derecha |
| 07 | 23 | OK |
| 0b | 24 | Vol+ |
| 58 | 25 | Vol- |
| 48 | 102 | Home |
| 5c | 14 (BACKSPACE) | Atrás (KEY_BACK 158 no funciona en el recovery) |
| 13 | 82 | Menú |

- `HandleMenuKey` de `librecovery_ui.so` parcheado para aceptar 19/24 arriba, 20/25 abajo, 23 seleccionar.
- Resultado: el mando controla el menú del recovery y sale con Atrás (confirmado por el usuario).

## USB y ADB en el recovery
- Con el cable puesto funciona: lectura de `usb_device` (sysfs) en `on boot` + `sys.usb.config adb`; gadget en alta velocidad; `adb root` válido (`ro.debuggable=1`).
- Desde Android: `adb reboot recovery` entra sin FEL.

## Estado y rollback
- boot_a = `firmware/recovery_build/v10/recovery_ir_v10.img` (sha256 `998853c0...f2f0`), boot_b = stock + volcados diag en 48-52 MiB, misc consumido.
- Rollback por FEL: `tools/restore_build_scripts/write_v6_boot_a_test.py restore` (boot_a, boot_b, misc desde `firmware/backup_fel/emmc_full_fel.img`).
- Flujo de escritura: FEL -> `sunxi-fel uboot u-boot-installer-probebase.bin` (aparece `/dev/sdb`) -> `chmod a+rw` -> desmontar automontajes de udisks -> script de escritura con verificación.

## Pendiente
- Entender por qué `multi_ir` no escribe en el recovery (baja prioridad).
- Partición `recovery` propia (hoy vive en boot_a).
- Devolver boot_a/boot_b/misc al estado definitivo al acabar.
