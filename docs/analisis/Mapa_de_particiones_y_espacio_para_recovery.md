---
tags: [hy300, particiones, recovery]
fecha: 2026-11-24
---
# Mapa de particiones (GPT del backup) y espacio para `recovery`

Parte de [[Plan y decisiones]] y [[HY300Pro]]. Fuente: `sfdisk -d` sobre `firmware/backup_actual/emmc_full.img` (solo lectura). Sector = 512 B. GPT: primer LBA usable 73728 (36 MiB), último 15269854. Antes de la GPT están boot0 (LBA 16 y 256) y boot_package (LBA 32800) fuera de las particiones.

| # | Nombre | Inicio | Sectores | Tamaño |
|---|---|---|---|---|
| 1 | bootloader_a | 73728 | 65536 | 32 MiB |
| 2 | bootloader_b | 139264 | 65536 | 32 MiB |
| 3 | env_a | 204800 | 512 | 256 KiB |
| 4 | env_b | 205312 | 512 | 256 KiB |
| 5 | boot_a | 205824 | 131072 | 64 MiB |
| 6 | boot_b | 336896 | 131072 | 64 MiB |
| 7 | vendor_boot_a | 467968 | 65536 | 32 MiB |
| 8 | vendor_boot_b | 533504 | 65536 | 32 MiB |
| 9 | super | 599040 | 5242880 | 2,5 GiB |
| 10 | misc | 5841920 | 32768 | 16 MiB |
| 11-16 | vbmeta_a/b, vbmeta_system_a/b, vbmeta_vendor_a/b | 5874688 | 256/128 | 128/64 KiB |
| 17 | frp | 5875712 | 1024 | 512 KiB |
| 18 | empty | 5876736 | 30720 | 15 MiB |
| 19 | metadata | 5907456 | 32768 | 16 MiB |
| 20 | private | 5940224 | 32768 | 16 MiB |
| 21-22 | dtbo_a/b | 5972992 | 4096 | 2 MiB |
| 23 | media_data | 5981184 | 32768 | 16 MiB |
| 24 | Reserve0 | 6013952 | 32768 | 16 MiB |
| 25 | UDISK (userdata) | 6046720 | 9223135 | ~4,4 GiB |

## Observaciones para la partición `recovery`
- Hoy no existe `recovery`; el recovery está en el ramdisk de `boot_a` (header v3). El u-boot incluye lógica de recovery (clave IR de recovery, "run sprite recovery") pero **no está comprobado** que arranque una partición llamada `recovery` ni cómo lee `misc` (BCB).
- Candidatos de espacio: `empty` (15 MiB, demasiado pequeña para un kernel de 22 MB + ramdisk), `Reserve0` (16 MiB), el slot B (`boot_b` 64 MiB y `vendor_boot_b` 32 MiB, que en esta unidad contienen datos) o recortar `UDISK` (el final del disco) para crear `recovery` de ~64 MiB, lo que borra userdata.
- Cambiar la GPT implica re-flashear la tabla (vía FEL/`sys_partition.fex`) y es el paso de mayor riesgo; antes hay que probar la restauración del backup.
- Pendiente (Paso 4): leer en solo lectura el BCB de `misc`, buscar en el u-boot los nombres de partición que arranca, y decidir si recovery va en partición nueva o se reutiliza el slot B.
