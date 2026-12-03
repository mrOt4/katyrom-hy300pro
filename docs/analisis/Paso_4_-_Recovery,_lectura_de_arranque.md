---
tags: [hy300, paso4, recovery, uboot]
fecha: 2026-11-24
---
# Paso 4 (lectura): cómo arranca y qué hace falta para un `recovery` propio

Parte de [[Plan y decisiones]] y [[HY300Pro]]. Mapa: [[Mapa de particiones y espacio para recovery]]. Detalle: `logs/paso4_recovery_lectura_20261124.md`. Todo en solo lectura sobre el backup.

## Hallazgo principal
El entorno del u-boot (`env_a`) ya define `boot_recovery=sunxi_flash read 45000000 recovery;bootm 45000000`: **el bootloader de fábrica sabe arrancar una partición `recovery`**. Hoy no existe en la GPT y `recovery` no está en `ab_partition_list`, así que sería una partición sin sufijo. Además hay clave IR de recovery y el BCB (`misc`) está a cero.

## Qué implica
- No hace falta cambiar el u-boot para tener recovery propio: GPT + `recovery.img` + BCB. (Por probar: que `boot-recovery` en `misc` dispare `boot_recovery`.)
- El kernel (5.4.99, ARM 32) ya trae PSI, eBPF, dm-verity, f2fs, fs-verity, overlayfs y binderfs. Faltan EROFS y userfaultfd.
- Vendor con VINTF `target-level=5` (Android 11).

## Android 14/15
Pendiente de investigar y sin garantías: ver [[Plan y decisiones]]. Puntos duros: 1 GB de RAM (haría falta variante Go), userspace de 32 bit, vendor y kernel de Allwinner de Android 11, y compatibilidad VINTF.

## Siguiente
1. Decidir de dónde sale el espacio para `recovery` (slot B, Reserve0 o recortar userdata).
2. Construir `recovery.img` desde el ramdisk de recovery de `boot_a` (probar sin escribir: comprobar estructura).
3. Probar el procedimiento de restauración antes de tocar la GPT (con confirmación del usuario).


## Actualización: recovery.img base (2026-11-24)
- Construido en el PC: `firmware/recovery_build/recovery_base.img` (35.688.448 B, sha256 `f2c06446…ef4b8e01`), **idéntico al contenido de `boot_a`** sin su pie AVB. El ramdisk de boot_a ya es un ramdisk de recovery completo (recovery, adbd, fastbootd, `recovery.fstab`, `init.recovery.sun50iw12p1.rc`); el modo lo decide `androidboot.force_normal_boot`.
- AVB: vbmeta_a firmado con RSA2048 (clave sha1 `67afecf1…`), con hashes de `boot`, `dtbo` y `vendor_boot`. La clave no aparece fijada en boot0/boot_package/env, así que no sabemos si u-boot rechazaría un vbmeta firmado con otra clave. `boot_recovery` carga con `sunxi_flash read` + `bootm`, sin llamar a AVB (sin probar).
- Falta: que u-boot arranque `recovery` con `force_normal_boot=0` (a verificar), un recovery con funciones propias (backup/flasheo/sideload) y la entrada GPT. Detalle: `logs/recovery_base_20261124.md`.


## Actualización: parche A, recovery_ir.img (2026-11-24)
- Parche binario de `Device::HandleMenuKey` en `librecovery_ui.so` (72 bytes en el hueco de 88): ARRIBA(19)/Vol+(24) suben, ABAJO(20)/Vol−(25) bajan, OK(23) selecciona; se mantienen los códigos estándar 103/108/114/115/28/116. Cualquier otro → sin acción.
- `firmware/recovery_build/recovery_ir.img` (35.704.832 B, sha256 `e1492d2f…ebf69`), construida y verificada en el PC (ramdisk descomprimido = cpio parcheado; kernel igual; 84 bytes distintos del original). **No probada en vivo.**
- Atrás/Home/Menú no hacen nada en AOSP 11. Pendiente: que el uinput del mando se detecte en recovery, modo teclas por defecto de `multi_ir`, y cómo mostrar el menú de texto con el mando.
- Detalle: `logs/parche_recovery_mando_20261124.md`. Ver [[Plan y decisiones]].
