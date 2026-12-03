---
tags: [hy300, plan, decisiones]
fecha: 2026-11-24
---
# Plan y decisiones (HY300 Pro)

Hub: [[HY300Pro]]. Memoria del objetivo en Claude: `project-objetivo-final-hy300`.

## Objetivo del usuario
1. Saber si el hardware está limitado por software. 2. Analizar firmware y compararlo con Tenkai. 3. Documentar todo aquí. 4. Recovery propio **en una partición `recovery` de la eMMC**. 5. ROM propia estable, rápida, fluida y con el máximo rendimiento, **lo más actualizada posible** (u-boot, parches de seguridad, versión de Android). 6. Instalar y verificar. Paso a paso, con validación del usuario.

## Decisiones tomadas
| Fecha | Decisión |
|---|---|
| 2026-11-24 | Launcher: reemplazar el de fábrica (HTCLauncherEN_QZ) por uno nuevo basado en el de `Gathin23/cleanyourtv`; hay que reimplementar batería, entrada DC y señal (ver [[Analisis - OTA, tienda, launcher y ramdisks]]). |
| 2026-11-24 | Recovery en partición propia de la eMMC (hoy el recovery vive dentro de `boot_a`; no existe `recovery`). |
| 2026-11-24 | Actualizar lo posible: u-boot, parche de seguridad, versión de Android. |
| 2026-11-24 | Conservar CloseDialog_L010 y las propiedades del ventilador ([[Paso 1 - Limitaciones por software (estatico)]]). |
| 2026-11-24 | Quitar StoreOS, EventUploadService, HtcOtaUpdate, UpdateService_L010 (tras comprobar la tolerancia de services.jar). |

## Estado de los pasos
- [x] Paso 1: límites por software ([[Paso 1 - Limitaciones por software (estatico)]])
- [x] Paso 2: T08 vs actual vs Tenkai ([[Paso 2 - Comparacion T08, actual y Tenkai]], [[Tenkai OS - analisis del hilo de XDA]])
- [ ] Paso 3: documentación (este índice; ver abajo lo que falta)
- [ ] Paso 4: recovery en partición propia
- [ ] Paso 5: ROM propia y actualizada
- [ ] Paso 6: instalar y verificar

## Viabilidad de "lo más actualizado posible" (valoración inicial, a validar en el Paso 4/5)
Es una estimación a partir de lo analizado; nada está probado.
- **Parche de seguridad (2022-02-05) y Android 11**: el sistema (`system`, `product`) se puede reconstruir y actualizar, pero el `vendor` (HAL, Mali, decodificador de vídeo, MEMC, keystone) y el kernel 5.4.99 son binarios de Allwinner sin fuentes públicas. Un Android más nuevo sobre ese vendor depende de la compatibilidad Treble/VINTF (vendor de Android 11, 32 bits): **no garantizada** y a probar sin riesgo (en el PC o con GSI) antes de nada.
- **Kernel**: 5.4.99 con módulos del BSP; sustituirlo implica recompilar todos los .ko del vendor. Poco realista sin fuentes; solo se podría parchear/recompilar si se consiguen las del BSP.
- **u-boot**: es el u-boot 2018 de Allwinner (2023-05-16), con boot0/FES propios por placa. No hay fuentes públicas completas para el H713 (el port de `shift/sun50iw12p1-research` está sin terminar). Cambiarlo es el paso de mayor riesgo y menor ganancia: **propuesta: mantener el bootloader de fábrica de nuestra placa** y solo modificar lo que cuelga de él (partición recovery, boot, ROM). Se reevaluará con datos.
- **Partición `recovery`**: exige modificar la tabla de particiones (GPT; `sys_partition.fex`) y que el u-boot arranque `recovery` según `misc` (BCB). Hay que comprobar el espacio libre (`empty`, `Reserve0`, `private`) y si el u-boot soporta `recovery` como partición. Se hace en el Paso 4, empezando por solo lectura.

## Pendiente de documentar (Paso 3)
- Procedimiento de restauración **probado** (ahora no lo hay).
- Mapa de particiones con sectores y qué se puede reutilizar para `recovery`.
- Estado de `qw` (daemon de root), no probado.
- Verificar tolerancia de services.jar al quitar apps.


## Decisiones del 2026-11-24 (tarde)
- **Por etapas**: 1) ROM Android 11 propia + recovery; 2) experimento con un Android más nuevo (hasta el último que sea compatible; el usuario no fija versión) sobre el vendor, solo tras tener restauración demostrada.
- **Recovery en el slot B**: la partición `recovery` sale de `boot_b` (64 MiB, mismos sectores 336896-467967) y, si hace falta, `vendor_boot_b` (32 MiB). Consecuencia: se pierde el A/B real (ya no habrá slot de respaldo ni OTA A/B). `ab_partition_list` del u-boot no incluye `recovery`; hay que comprobar que el u-boot no espera `boot_b`. Primero cambiar solo el nombre en la GPT, sin mover sectores.
- **u-boot**: el usuario permite buscar uno más nuevo en línea o reconstruirlo a partir de lo que se encuentre. Hallazgos de la búsqueda (datos de terceros, sin verificar):
  - El u-boot mainline no menciona el H713 ni sun50iw12p1; sí hay soporte para H616, A133, A733 y T113s. El H713 se considera cercano a la familia H616/H6 (por confirmar).
  - `shift/sun50iw12p1-research`: u-boot basado en H6 con DRAM DDR3-1600 extraída de boot0; **sin probar en hardware**.
  - `lolmam/HY300-H713-Research`: investigación de firmware de un HY300 Pro+ (volcado, root), no kernel/u-boot.
  - Camino realista: u-boot nuevo propio = muy arriesgado (DRAM, boot0 firmado, TOC/secure). Solo con FEL y un método de recuperación probado. De momento se mantiene el de fábrica.
- **Android más nuevo**: según la documentación de VINTF (resultado de búsqueda), Android 16 soporta niveles FCM 6 a 202504, es decir, el nivel 5 de nuestro vendor (Android 11) quedaría fuera. Para 14/15 no está claro; habría que subir el `target-level` del manifest del vendor y comprobar que las versiones de HAL (audio 6.0, etc.) las acepta. Se verificará con las matrices de compatibilidad de la imagen objetivo antes de intentar nada.


## Requisito: mando original (2026-11-24)
El recovery y la ROM completa deben manejarse con el mando IR que trae el proyector.
- Cadena: `sunxi-ir` -> `multi_ir` -> uinput `sunxi-ir-uinput` + keylayouts `customer_ir_*.kl`. Ya está entera en el ramdisk del recovery (multi_ir + todos los keylayouts + `start multi_ir`).
- u-boot tiene `ir_boot_recovery`: 18 parejas (código, dirección) de mandos que entran en recovery (mantener tecla ~3 s), más teclas ADC recovery/fastboot.
- Pendiente: capturar las teclas reales del mando (getevent solo lectura), comprobar que la UI del recovery las acepta, y que el nuevo launcher navegue por D-pad.
- Detalle: `logs/mando_ir_recovery_20261124.md`.


### Captura real del mando (2026-11-24)
- Mando = dirección IR 0xff00, layout `customer_ir_00ff.kl`. Códigos: ↑0x03 ↓0x02 ←0x0e →0x1a OK 0x07 Atrás 0x5c Home 0x48 Menú 0x13 Vol+ 0x0b MOUSE 0x82.
- El sistema arranca en **modo ratón** (flechas = puntero, OK = clic, event7); la tecla MOUSE alterna a modo teclas.
- multi_ir emite códigos Linux pequeños (3, 4, 24, 82…) para el .kl de Android, no KEY_UP/DOWN/ENTER estándar → el recovery AOSP necesita un keymap propio o multi_ir configurado en modo estándar.
- u-boot: Home o Vol+ mantenidos ~3 s al arrancar entran en recovery (entradas 0x48 y 0x0b con 0xff00; sin probar).
- Pendiente: flechas en modo teclas, Vol−, revisar teclas que usa el binario recovery. Tabla completa en `logs/mando_ir_recovery_20261124.md`.


### El recovery actual no responde al mando (2026-11-24)
- Análisis estático: `AwDevice` (librecovery_ui_ext.so) no sobrescribe `HandleMenuKey`; `Device::HandleMenuKey` de AOSP solo acepta Linux 0x67–0x74 (KEY_UP/DOWN/POWER…) y 0x1c (KEY_ENTER).
- El mando emite 19/20/23/4… (códigos del .kl de Android) → no encajan. Hace falta: (A) parche binario de HandleMenuKey, (B) recompilar la ext con AwDevice propio, o (C) demonio traductor a teclado virtual. Recomendado empezar por (A).
- Sin verificar: detección del uinput en recovery y modo teclas por defecto. Detalle en `logs/mando_ir_recovery_20261124.md`.


## Corrección de rumbo (2026-11-25): el U-Boot actualizado es parte del objetivo
El usuario aclara que **el objetivo es llegar a un U-Boot más reciente para poder usar la versión de Android más reciente compatible con el proyector** y construir la ROM propia sobre ella. Android 11 NO es el destino:
- La etapa 1 (Android 11 propio + recovery) es solo la **base segura y de referencia** (restauración demostrada, hardware verificado, launcher y debloat probados), no el objetivo final.
- La línea de "mantener el U-Boot de fábrica" es provisional: se conserva únicamente mientras no haya un U-Boot nuevo viable y un método de recuperación probado por FEL. Un U-Boot actual es requisito para el Android nuevo (arranque, AVB, particiones dinámicas, A/B).
- Existe ya trabajo previo: `tools/h713_build/out/` (u-boot-h713-probe, installer probebase/hy300pro, bl31) que ya se usa por FEL para exponer la eMMC.

### Hoja de ruta revisada
1. Documentación (esta nota y las nuevas: [[Recovery v10 y mando IR]], [[Logos de arranque]]).
2. Auditoría de `system`/`vendor`/`product` y compatibilidad (Treble/VINTF) con Android más nuevo.
3. U-Boot nuevo: investigar/portar (H713 ~ familia H616/H6; shift/sun50iw12p1-research), probarlo **solo en RAM por FEL** antes de escribir nada.
4. Android más nuevo compatible sobre el vendor (GSI o build propio), con U-Boot nuevo.
5. Etapa 1 Android 11 como respaldo/base verificada, en paralelo si hace falta.
6. Launcher nuevo (base cleanyourtv), partición `recovery` propia, logos, estado final de boot_a/boot_b/misc.


## Decisión (2026-11-25): destino Android 12; Android 11 limpio como base
Tras el análisis de [[Paso 2b - Compatibilidad del vendor con Android nuevo]] y [[Alcance de los parches de Allwinner en el framework]]:
- **Destino**: Android **12** (nivel de vendor 5 aceptado, kernel 5.4 soportado en AOSP, mapper 2.x, RAM low_ram). Android 13 como experimento posterior; 14 y 15 solo si se demuestran; 16 descartado (FCM 5 deprecado).
- **Etapa 1 (base verificada)**: Android 11 propio, limpio (sin bloatware) + recovery + launcher nuevo, con **todas** las funciones del proyector verificadas una a una. Sirve de respaldo y de referencia funcional para la etapa 2.
- **Etapa 2**: Android 12 sobre el mismo vendor, portando los parches de Allwinner (`PrjScreen`, `Multiir`/`TvWindowManager` en `system_server`, libs `softwinner`) y comprobando cada función de la lista de control.
- **Requisito irrenunciable**: no perder ninguna funcionalidad del proyector (trapecio, enfoque motorizado, entrada de señal, MEMC, audio, mando IR en modo ratón, ventilador). Una función que no se pueda portar frena la etapa 2.
- **U-Boot nuevo**: sigue siendo objetivo del usuario, pero no bloquea Android 12; se evalúa en paralelo y solo se escribe tras probarlo por FEL.
