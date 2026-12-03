---
tags: [target, hy300, allwinner, h713, android11]
estado: paso-3-documentacion
---
# Magcubic HY300 Pro (Allwinner H713)

Proyecto: ROM personalizada sin bloatware, actualizada, con recovery propio en la eMMC, que conserve todo el hardware. Carpeta de trabajo: `~/proyectos/hy300-custom-rom`. Plan y decisiones: [[Plan y decisiones]].

## Identificacion
| Campo | Valor |
|---|---|
| Modelo | `HY300Pro` (`ro.product.device=adt3`) |
| SoC | Allwinner H713 (`sun50iw12p1`), Android en 32 bit |
| Fingerprint | `ADT-3/adt3/adt3:11/RP1A.201005.006/eng.projector.20240716.173712:user/release-keys` |
| Display ID | `UI_Veng.projector.20250117.194417` (posterior al T08) |
| Android | 11, parche de seguridad 2022-02-05 |
| USB | VID:PID `1f3a:1001` (modo normal); `1f3a:efe8` seria FEL |
| ADB | por USB (no hay ADB por WiFi). Serial `<SERIAL>` |
| Root | no: `adb shell` es uid 2000, build `user`, `ro.secure=1` |

## Particiones y arranque
- eMMC `mmcblk0`: 15.269.888 sectores (7.818.182.656 bytes), GPT de 25 particiones: [[Mapa de particiones y espacio para recovery]].
- **A/B retrofit**, slot activo `_a`. No hay particion `recovery` (vive en el ramdisk de `boot_a`).
- **Particiones dinamicas**: `system`, `vendor` y `product` dentro de `super` (2,5 GB).
- AVB 2.0, `vbmeta.device_state=locked`. Kernel 5.4.99 (32 bit), SELinux en permissive.
- En esta unidad `boot_b` NO esta a cero (tiene `ANDROID!`), a diferencia de lo que dicen los repos.

## Estado del proyecto
- [x] Fase 0: dispositivo identificado y backup bit a bit -> [[Backup eMMC 2026-11-24]]
- [x] Paso 1: limites por software -> [[Paso 1 - Limitaciones por software (estatico)]]
- [x] Paso 2: T08 vs actual vs Tenkai -> [[Paso 2 - Comparacion T08, actual y Tenkai]]
- [ ] Paso 3: documentacion completa (en curso)
- [ ] Paso 4: recovery en particion propia
- [ ] Paso 5: ROM propia y actualizada
- [ ] Paso 6: instalar y verificar (siempre con confirmacion previa)

## Notas
- Analisis: [[Fase 1 - extraccion y comparacion con T08]], [[Fase 1 - super y apps]], [[Fase 1 - inventario de APKs]], [[Analisis - OTA, tienda, launcher y ramdisks]], [[Analisis - EventUploadService y ExpandSDK]], [[Dependencias entre apps y hallazgos de sistema]]
- Referencias: [[Tenkai OS - analisis del hilo de XDA]], [[Referencias HY300]]
- Procedimiento: [[Procedimiento ADB seguro (dos dispositivos)]]
- Logs en el repositorio: `logs/` (ventilador, mediciones, comparacion T08).


## Actualización 2026-11-25
- [x] Recovery propio v10 en boot_a con mando IR funcionando -> [[Recovery v10 y mando IR]]
- [x] Logo de arranque de Magcubic cambiado; animación de Android analizada (aparcada) -> [[Logos de arranque]]
- Objetivo corregido: U-Boot más reciente -> Android más reciente compatible; Android 11 es solo la base segura. Ver "Corrección de rumbo" en [[Plan y decisiones]].

## Actualización 2026-11-27
- Android 12 TV instalado y en pruebas. Estado actual, pendientes y cómo retomar: [[Estado y pendientes - 2026-11-27]] (sustituye a la lista "Estado del proyecto" de arriba, que es anterior).
- Historial: [[Plan - U-Boot nuevo y Android 12]].

- Entrada HDMI compilada y comprobada en el PC, sin flashear: [[Entrada HDMI en Android 12 TV - 2026-11-27]].
