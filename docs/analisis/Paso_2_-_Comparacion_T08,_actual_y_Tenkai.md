---
tags: [hy300, paso2, analisis]
fecha: 2026-11-24
---
# Paso 2: comparación T08 vs actual vs Tenkai

Parte de [[HY300Pro]]. Relacionado: [[Paso 1 - Limitaciones por software (estatico)]], [[Tenkai OS - analisis del hilo de XDA]], [[Fase 1 - extraccion y comparacion con T08]]. Detalle y cifras: `logs/paso2_comparacion_t08_actual_20261124.md`.

## Resumen
- T08 (abr 2024, `h713_tuna_p3`) y actual (ene 2025) comparten base: `build.prop` de system idéntico salvo fechas/fingerprint, mismo SoC y mismo kernel 5.4.99 recompilado.
- Mismo `super` lógico (system/vendor/product); el T08 trae 3 GiB, el eMMC actual 2,5 GiB.
- El vigilante de ventilador (`t08_fan_series`, `android.htc.fanctrl`) existe en ambos.

## APKs
| | T08 | Actual |
|---|---|---|
| Terceros preinstalados | Netflix, Prime, Disney+, HBO, YouTube TV, Kodi, Nova, Aptoide, AirPin, Chrome | ninguno |
| Capa de servicio | HtcOtaUpdate, UpdateService_L010 | + StoreOS, EventUploadService, ExpandSDK, NFXAccessibility |
| Ajustes | HotackSettingsT08 1.0.9 | 1.6.8 |
| Launcher | HTCLauncherHighEnglishT08 | HTCLauncherEN_QZ 1.4.5 |

## Vendor
117 ficheros distintos (módulos, HAL audio, hwcomposer, decodificadores, firmware AIC8800, sepolicy). Cambios de configuración relevantes: `fastboot` en userdata, `/oem` 0777, `persist.sys.t08_fan_series=1`, `is_heidibaizi=1`, `eshare.device_prefix=HY300Pro-`, densidad 240.

## Bootloader
Ambos usan u-boot 2018 (2023-05-16) con `sunxi-package` en LBA 32800 y boot0 en LBA 16, pero los binarios difieren. El `fes1.fex` del T08 **no queda probado** como válido para esta placa: usar el boot0/boot_package de nuestro propio backup.

## Tenkai
Coincide en quitar StoreOS, EventUploadService y UpdateService_L010. Para nosotros además se conserva CloseDialog_L010 (ventilador), htcsettings y pruebas de fábrica. Tenkai es cerrado, de otra placa (L018) y con firma propia: solo sirve como referencia de qué quitar y cómo flashear por FEL.

## Decisiones propuestas para la ROM
- Quitar: StoreOS, EventUploadService, HtcOtaUpdate, UpdateService_L010 (solo con la prueba previa de tolerancia de `services.jar`), telemetría del launcher.
- Conservar: CloseDialog_L010, htcsettings, HYK_TEST, ExpandSDK (revisar), servicios de entrada y keystone/foco.
- Pendiente: launcher (mantener y neutralizar Baidu/aodintech, o reemplazar).
