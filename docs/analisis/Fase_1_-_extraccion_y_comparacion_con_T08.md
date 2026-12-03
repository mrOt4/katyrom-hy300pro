---
tags: [hy300, fase1, analisis]
fecha: 2026-11-24
---
# Fase 1 (inicio): particiones extraidas del backup vs firmware T08

Parte de [[HY300Pro]]. Origen: [[Backup eMMC 2026-11-24]].

## Extraccion (local, con offsets de la GPT)
`dd if=emmc_full.img bs=512 skip=<inicio> count=<sectores>` a `firmware/actual_extraido/` (hashes en `logs/actual_extraido.sha256`):

| Particion | Inicio (sector) | Sectores | Tamano |
|---|---|---|---|
| boot_a | 205824 | 131072 | 64 MiB |
| vendor_boot_a | 467968 | 65536 | 32 MiB |
| vbmeta_a | 5874688 | 256 | 128 KiB |
| dtbo_a | 5972992 | 4096 | 2 MiB |
| super | 599040 | 5242880 | 2,5 GiB |

## Comparacion con el T08 (`firmware/extraido/*.fex`)
- Version: actual `UI_Veng.projector.20250117.194417` (ene 2025) vs T08 `UI_Veng.projector.20240419.201337` (abr 2024) -> el firmware actual es mas nuevo.
- `boot_a` vs `boot.fex`: ambos `ANDROID!`, header v3, mismo tamano de particion, pero **el kernel cambia** (21.972.620 vs 21.971.532 bytes).
- `vendor_boot`, `dtbo`: mismo tamano, contenido distinto.
- `vbmeta_a`: 128 KiB en eMMC vs 4 KiB en T08 (imagen recortada); contiene `vbmeta_system` y `vbmeta_vendor`.
- `super`: el T08 (`super.fex`) esta en formato **sparse** (`3aff26ed`); el del backup es raw (metadatos LP `gDla` en el offset 4096). Hay que convertir o usar `lpunpack` antes de comparar contenido.
- Un `cmp` directo no es valido para `super` ni `vbmeta` por el formato distinto.

## Siguiente
- Obtener `lpunpack` / `simg2img`, sacar `system`, `vendor`, `product` del `super` actual y montarlos o extraerlos.
- Listar APKs y servicios; comparar con el T08 y con Tenkai OS para el debloat.
- Descomprimir el ramdisk de `boot_a` / `vendor_boot_a` y revisar los `init.rc`.
