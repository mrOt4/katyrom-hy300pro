---
tags: [hy300, backup, adb, emmc]
fecha: 2026-11-24
---
# Backup completo del eMMC (estado actual, posterior al T08)

Parte de [[HY300Pro]]. Ficheros en `~/proyectos/hy300-custom-rom/firmware/backup_actual/`.

## Por que se pudo sin root
`/dev/block/mmcblk0` (disco entero) es `brw-rw-rw- system system`, legible por el usuario `shell`. Los nodos de particion (`mmcblk0p*`, `by-name/*`) son `root:root` y NO se pueden leer. Metodo documentado en los repos de YuujiLab y well0nez ([[Referencias HY300]]) y confirmado en esta unidad.

## Metodo
Script `scripts/dump_emmc_chunks.sh <serial> [dir_salida] [log]`:
- Verifica `ro.product.model == HY300Pro` antes de leer; si no, aborta.
- 30 trozos (29 x 256 MiB + 1 x 32 MiB = 7.456 MiB) con
  `adb -s <serial> exec-out "dd if=/dev/block/mmcblk0 bs=1M skip=N count=M status=none"`.
- Timeout de 240 s y 3 intentos por trozo; reanudable (salta los trozos con tamano exacto).
- Solo lectura en el proyector.

## Problema encontrado: cuelgues del enlace USB
- Un volcado en un unico flujo se paro a los 322 MB y no avanzo en 1 hora (sin errores). Causa NO diagnosticada.
- En trozos hubo 1 timeout (trozo 26) y, en la segunda lectura con el puerto antiguo, 2 mas (trozo 4). Todos se recuperaron al reintentar.
- Cambiando a un puerto USB trasero directo (`usb:1-1`, sin cadena de hubs) no hubo ningun fallo en el resto de la segunda lectura.
- El estado `offline` de adb tambien aparecio varias veces: desactivar/reactivar depuracion USB, reconectar y `adb kill-server` lo resolvieron.
- Leccion: usar siempre trozos con timeout y un puerto USB directo.

## Resultado
- `emmc_full.img`: 7.818.182.656 bytes, solo lectura.
- sha256: `20af79bf65a56bbf78e3d39e228c25398bb5ac3fbc60bd517ae99e3c639cfcf5`
- Hashes por trozo: `logs/emmc_chunks_dump1.sha256`.

## Verificacion
- GPT valida (principal y respaldo), 25 particiones, igual a `by-name`.
- Cabeceras: boot_a/boot_b `ANDROID!`, vendor_boot_a `VNDRBOOT`, vbmeta_a `AVB0`, super `gDla`.
- Segunda lectura completa comparada con `cmp`: 22/30 trozos identicos. Los 8 distintos (11 a 18) tienen **todas** las diferencias (692.930 sectores) en `UDISK` (userdata). Todo lo demas es identico en ambas lecturas -> la lectura es estable y sin corrupcion.
- La segunda lectura se borro tras comparar.

## Salvedades
- `userdata` es una instantanea de un sistema en marcha: puede no ser coherente. Para restaurar, preferir `super`, `boot`, `vendor_boot`, `vbmeta` y dejar que `userdata` se recree.
- **No hay un procedimiento de restauracion probado desde esta imagen cruda.** Vias documentadas: `update.img` de fabrica por USB (`update/auto_update.txt`) o FEL con PhoenixUSBPro. Existe anti-rollback (`pst write firmware_version`) a tener en cuenta.
- No escribir NUNCA con `dd of=/dev/block/mmcblk0`, aunque el nodo sea escribible segun los repos.
