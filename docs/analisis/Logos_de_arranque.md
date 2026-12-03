---
tags: [hy300, logo, bootanimation]
fecha: 2026-11-25
---
# Logos de arranque (Magcubic y Android)

Hub: [[HY300Pro]].

## 1. Logo de Magcubic (U-Boot) - HECHO
- `bootlogo.bmp` en la FAT16 de `bootloader_a` y `bootloader_b`: 1280x720, 32 bpp BGRA, top-down (altura -720), 3.686.454 B, cabecera de 54 B.
- Sustituido por una foto del usuario, parcheando los bytes en sitio (offset de partición 0x348a00, fichero contiguo) para no tocar FAT ni directorios.
- Script: `tools/restore_build_scripts/write_bootlogo.py [write|restore]`; originales en `firmware/analisis_logo/`. Log: `logs/escritura_bootlogo_20261125.log`. Confirmado en el equipo; el recorte se ajustará más adelante.
- Aviso: el automontaje de udisks activa el flag "dirty" de la FAT (byte 37 del sector 0); el script lo tolera y lo restaura.

## 2. Animación de Android - ANALIZADA, aparcada
- La que se ve ("SMART PROJECTOR") **no** es la de `/system/media` (esa dice "Alwtniet", 1 fotograma BMP).
- Es `media/bootanimation.zip` en la partición `media_data` (p23, FAT16 etiqueta "G", montada como `/oem`; el orden de búsqueda de Android es /oem/media, /product/media, /system/media).
- Zip sin comprimir (store), 2.053.843 B, `desc.txt` = `1280 720 10` + `p 0 0 part0`; 35 JPEG en escala de grises (`part0/01.jpg`...`35.jpg`, 55-63 KB).
- Plan al retomarlo: zip nuevo (JPEG en color, <= tamaño original para no tocar la FAT), parche en p23, verificar en copia, rollback desde backup y escritura por FEL con confirmación.
- Material en `firmware/analisis_bootanim/` (`oem_zip/`, `oem_ext/`, `oem_montage.png`).

## Actualización 2026-11-26: logo de la perra
- Sustituido `bootlogo.bmp` en bootloader_a/b por la cara de la perra centrada sobre negro (1280x720, cara 852x662). Generado con `tools/restore_build_scripts/make_bootlogo_perra.py`; escrito con `write_bootlogo.py write` (log `logs/escritura_bootlogo_perra_20261126.log`, sha256 de ambas particiones 6f0c9b61..., GPT intacta).
- Copias en `bootlogo/bootlogo_perra_1280x720.{bmp,png}`; logo anterior en `firmware/logo_nuevo/bl_*.prev` y `bootlogo_anterior.bmp`. `write_bootlogo.py restore` vuelve al de fábrica.
