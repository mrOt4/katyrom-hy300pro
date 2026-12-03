---
tags: [hy300, restauracion, fel]
fecha: 2026-11-24
estado: diseñado-no-probado
---
# Procedimiento de restauración (FEL y USB)

Parte de [[Plan y decisiones]] y [[HY300Pro]]. Detalle técnico en `logs/restauracion_fel_20261124.md`. **Diseñado, no probado; no se ha escrito nada en el proyector.**

## Base
Backup `emmc_full.img` (7.818.182.656 B, disco completo) con sha256 verificado el 2026-11-24. Contiene boot0 (LBA 16), boot_package (LBA 32800), GPT y las 25 particiones: ver [[Mapa de particiones y espacio para recovery]].

## Vías (fuentes de terceros, ninguna probada aquí)
1. **USB `auto_update.txt`** (u-boot ejecuta `sunxi_flash write update/update.img firmware`): sin cable ni PC; necesita u-boot funcional.
2. **FEL + PhoenixUSBPro / OpenixCLI** (Windows): vía de ladrillo; cable USB-A a USB-A.
3. **`sunxi-fel` Linux**: sunxi-tools 1.4.2 instalado NO soporta H713 (0x1860) y solo accede a RAM; no basta para restaurar. El parche de terceros tiene un defecto (el watchdog se mueve a la entrada H713).

## Paquete propio
Esqueleto = imagen T08 (IMAGEWTY, 48 ficheros). **El layout T08 difiere del nuestro solo en `super`** (3 GiB frente a 2,5 GiB), lo que desplaza 16 particiones 512 MiB, así que no sirve tal cual. Hay que sustituir `sys_partition.fex`, `sunxi_gpt.fex` (primeros 8 KiB del backup), parchear `sunxi_mbr`/`dlinfo`, usar boot0+boot_package propios y las particiones propias (super en sparse), y recalcular sumas V*.fex con `awimg.py`.

## Sin probar (bloquea flashear)
Entrada en FEL y aceptación de imagen propia; compatibilidad DRAM de `fes1` con esta placa; formato `sunxi_mbr`/`dlinfo`; comportamiento de AVB con imágenes modificadas.

## Siguiente (solo PC)
Construir `update_restore.img` y compararla byte a byte con el backup; compilar sunxi-fel con H713 desde fuentes oficiales para lecturas FEL de solo lectura.
