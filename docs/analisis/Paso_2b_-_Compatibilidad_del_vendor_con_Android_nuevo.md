---
tags: [hy300, vendor, treble, vintf, android]
fecha: 2026-11-25
---
# Compatibilidad del vendor con un Android más nuevo (solo lectura)

Hub: [[HY300Pro]]. Contexto: [[Plan y decisiones]] (corrección de rumbo: U-Boot y Android nuevos).
Fuente: `firmware/actual_extraido/super_parts/vendor_a.img` (debugfs, solo lectura) y `firmware/actual_sistema/vendor/etc/vintf/`. Nada de esto está probado en el equipo; lo marcado "verificar" depende de las matrices de AOSP.

## Datos del vendor actual
| Campo | Valor |
|---|---|
| FCM del vendor (`target-level`) | **5** (Android 11) |
| `ro.vndk.version` | 30 |
| Userspace | **solo 32 bit**: `abilist=armeabi-v7a,armeabi`, `zygote32`, solo `/vendor/lib` (no hay lib64) |
| Kernel | 5.4.99-00111 (build 2025-01-17), ARM 32 bit, GCC 5.3 Linaro, 43 módulos `.ko` en `/vendor/lib/modules` |
| Plataforma | `ro.board.platform=ares`, `ro.product.board=exdroid`, A/B retrofit + dynamic partitions + virtual A/B declarado |
| RAM | 1 GB (zram activado) |
| GPU | `libGLES_mali.so` (blob Mali-G31 de Allwinner, sin fuentes) |

## HALs declarados (todos HIDL salvo power)
audio 6.0 (+effect 6.0), bluetooth 1.0, camera.provider 2.4 (external/legacy), drm 1.0 + clearkey/widevine 1.3, gatekeeper 1.0, graphics allocator 2.0, **composer 2.2**, **mapper 2.1** (passthrough 32+64), health 2.1, keymaster 4.1, media.omx 1.0, memtrack 1.0, soundtrigger 2.0, tv.cec 1.0, tv.input 1.0, thermal 1.0/2.0, usb 1.0, wifi 1.4 + hostapd 1.2, boot 1.1, cas 1.2, **power AIDL**. Más HALs propios de Allwinner: `vendor.aw.hardware.btvserver@1.0`, `vendor.aw.homlet.tvsystem.tvserver@1.0` (los consume el framework de Allwinner, ver [[Analisis - OTA, tienda, launcher y ramdisks]]).
Códecs: `libOmxVdec/Venc/Core`, `libvdecoder` (Cedar, cerrados). Hardware de vídeo en la ruta OMX, no Codec2.

## Mapa Android -> FCM (documentación AOSP, [FCM](https://source.android.com/docs/core/architecture/vintf/fcm))
Android 11 = 5, 12 = 6, 13 = 7, 14 = 8, 15 = 202404, 16 = 202504. Un framework nuevo exige que el vendor declare un nivel soportado por sus matrices. Android 16 arranca en el nivel 6 (nuestro 5 queda fuera salvo subir el `target-level`).
Verificar: hasta qué nivel mínimo acepta cada framework (14 y 15 podrían seguir aceptando el 5; hay que leer `compatibility_matrix.*.xml` de la imagen destino).

## Valoración preliminar (a validar)
1. **Android 12 y 13**: es lo más plausible. Los HALs HIDL (audio 6.0, composer 2.2, mapper 2.1, OMX 1.0, camera 2.4) siguen en esas matrices. Con 1 GB de RAM habría que usar configuración Go/low-RAM.
2. **Android 14 y 15**: dudoso. Probable que se mantengan los HIDL declarados, pero riesgo alto en gráficos (blob Mali antiguo, mapper 2.1), en el kernel 5.4 de 32 bit sin GKI y en la RAM de 1 GB.
3. **Android 16**: exigiría subir el `target-level` por encima de lo que el vendor realmente implementa. No recomendable.
4. **Kernel y GPU son el cuello de botella real**, no el U-Boot: el kernel 5.4.99 (32 bit, BSP Allwinner) y los blobs (Mali, Cedar, MEMC/keystone) no se pueden actualizar sin fuentes. Un framework nuevo sobre ese kernel necesita las funciones que ese framework exija al kernel (verificar en los requisitos de kernel de AOSP).
5. **U-Boot**: el de fábrica ya carga boot header v3 + vendor_boot + super + AVB 2.0 (lo demostramos con el recovery propio). Un U-Boot nuevo no desbloquea por sí solo un Android más reciente; ayudaría para particionado/A-B/AVB y mantenimiento. Es un objetivo del usuario, pero su beneficio técnico para la versión de Android es menor que el del kernel/vendor.
6. Sin lib64: hay que comprobar que el Android destino admita un build 32 bit puro (GSI arm32). Verificar.

## Siguientes comprobaciones sin riesgo
- Descargar matrices de compatibilidad de Android 12/13/14/15 (AOSP) y compararlas con el manifest real (`vintf` de `vendor`, `odm`, `system_ext`) usando `checkvintf` o diff manual.
- Comprobar versión del driver Mali (`strings libGLES_mali.so`) y qué exige Skia/HWUI de cada Android.
- Revisar dependencias de `system_ext`/`product` con HALs propios de Allwinner (tvserver, btvserver).
- Probar un GSI arm32 solo en RAM/en otro entorno antes de pensar en escribir nada.


## Resultado de comparar con las matrices de AOSP (2026-11-25)
Método: `hardware/interfaces/compatibility_matrices/compatibility_matrix.5.xml` (y 6) de las ramas `android11..16-release` de AOSP, descargadas a `firmware/aosp_matrices/`, contra el manifest real del vendor. Script: `tools/analisis/vintf_check.py` (solo HALs obligatorios, es decir, sin `optional="true"`; criterio: la versión mayor coincide y el vendor tiene minor >= el mínimo pedido). Es una comparación de HALs, no sustituye a `checkvintf` ni a la prueba real.

| Rama AOSP | Ficheros de nivel disponibles | Matriz nivel 5 | HALs obligatorios que faltan al vendor |
|---|---|---|---|
| Android 11 | 3, 4, 5 | completa | ninguno |
| Android 12 | 3-6 | completa | ninguno |
| Android 13 | 3-7 | completa | ninguno |
| Android 14 | 4-9 | completa | ninguno |
| Android 15 | 5-8, 202404, 202504 | completa pero **sin ningún `optional`** | resultado no concluyente: salen ~40 HALs "faltantes" (radio, automotive, biometría...) que ningún dispositivo sin ellos podría cumplir; parece un artefacto del fichero fuente |
| Android 16 | 5-8, 202404, 202504, 202604 | **vacía**: comentario "Android R FCM has been deprecated", solo se conserva para la config de kernel android11-5.4 | no aplica |

Conclusiones:
1. Para Android 12, 13 y 14 el nivel 5 sigue vigente y el vendor cumple los HALs obligatorios de la matriz de nivel 5. Eso no prueba que arranquen: faltan las matrices de los demás niveles, el manifest del framework y los requisitos de kernel.
2. Android 15: la matriz de nivel 5 sigue publicada, pero sin marcas `optional`; hay que comprobar cómo la trata el build real antes de decidir.
3. Android 16: la FCM 5 está marcada como deprecada (vacía), lo que apunta a que un vendor de nivel 5 ya no es una combinación soportada.
4. Faltan por comprobar: (a) la matriz del **vendor** (`compatibility_matrix.xml`, lo que el vendor exige al framework: `android.frameworks.schedulerservice`, `hidl.allocator`...) frente al manifest del framework de cada versión; (b) requisitos de kernel (configs de `android11-5.4`); (c) la deprecación de FCM por versión.
5. Candidato actual: **Android 12 a 14**; Android 15 por confirmar; Android 16 descartado de momento.


## Kernel (2026-11-25)
Config real extraída del kernel (`IKCFG_ST` embebido en `firmware/recovery_build/v7/u6/kernel`) -> `firmware/kernel_cfg/kernel_config.txt` (140 KB). Requisitos de `kernel/configs` de AOSP (rama main) descargados a `firmware/kernel_cfg/*_base.config`. Script: `tools/analisis/kconfig_check.py`. Solo se comparan las opciones del `android-base.config`; no hay compilación ni prueba.

| Requisito AOSP | Opciones exigidas | Incumplidas |
|---|---|---|
| Android 11, kernel 5.4 (`r/android-5.4`) | 247 | **1**: `NFS_FS` (pide apagado, está activo; irrelevante en la práctica) |
| Android 12, kernel 5.4 (`s/android-5.4`) | 254 | **6**: `CRYPTO_CHACHA20POLY1305`, `CRYPTO_XCBC`, `SONY_FF`, `TRACE_GPU_MEM`, `XFRM_MIGRATE`, `NFS_FS` |
| Android 13, ref. 5.10 (`t/android-5.10`) | 267 | 18 (añade `BLK_INLINE_ENCRYPTION`, `FS_ENCRYPTION_INLINE_CRYPT`, `DM_DEFAULT_KEY`, clang/LLD, `NET_ACT_*`...) |
| Android 14, ref. 6.1 (`u/android-6.1`) | 263 | 19 |

Hallazgos:
- El kernel 5.4.99 de Allwinner cumple casi todo el `android-base.config` de Android 11 y 12. Las 5 diferencias de Android 12 son opciones de red/crypto/HID/trazas: se resuelven reconfigurando y recompilando el kernel, **pero no tenemos las fuentes del BSP** (ver Paso 1). Sin fuentes solo se puede vivir con lo que hay.
- `kernel-lifetimes.xml` (AOSP): existen las ramas `android11-5.4` y `android12-5.4` (no GKI, `eol=2026-01-01`, "no-releases: non-GKI kernel"). **No hay rama 5.4 para Android 13 ni 14**; sus configs de referencia son 5.10/5.15/6.1. Las 18-19 opciones que fallan en 13/14 incluyen cifrado inline por hardware y toolchain clang: no son realistas en este kernel.
- Android 12 es el máximo con soporte "oficial" de kernel 5.4 en AOSP. Android 13+ sobre 5.4 sería terreno no soportado (puede funcionar o no; hay que probarlo).
- Verificar: si el `kernel` del framework (FCM 7/8) acepta 5.4.x como versión de kernel mínima (en las matrices de nivel 7/8 los requisitos de kernel ya no aparecen en el XML; están en kernel/configs).


## Mali, system_ext y RAM (2026-11-25)

### GPU (`firmware/analisis_mali/`, solo estático)
- `libGLES_mali.so` 32 bit, 12,8 MB, "for Android 30": **OpenGL ES 3.2 v1.r20p0-01rel0** (Bifrost, G31). Driver de kernel `mali_kbase.ko` del BSP.
- **Sin Vulkan en la ruta del vendor**: no hay `vulkan.*.so` en `/vendor/lib/hw` y `ro.hwui.use_vulkan` está vacío (solo cadenas internas de "Vulkan Bound Buffer Memory" del compilador). El hardware dice Vulkan 1.1 pero este stack no lo expone: Android nuevo funcionaría con HWUI sobre GLES; los requisitos de Vulkan del CDD recientes (p. ej. handhelds 64 bit) no nos aplican al ser 32 bit.
- r20p0 (2019-2020) es un blob viejo, con gralloc/mapper HIDL 2.0/2.1. Android 12/13 siguen usando mapper 2.x vía HIDL; 14+ prefieren mapper 4/5 (AIDL): riesgo de incompatibilidad grande, sin posibilidad de actualizar sin el blob del BSP.

### Dependencias del framework con HALs de Allwinner
- Servicio `tvserver` (`/vendor/bin/hw/tvserver`, HIDL `vendor.aw.homlet.tvsystem.tvserver@1.0::ITvServer`, clase `early_hal`, root) + `vendor.aw.hardware.btvserver` + `vendor.aw.hardware.pqcontrol` (calidad de imagen) en `vendor_hwservice_contexts`.
- **El `product` impone esas HALs**: `product/etc/vintf/compatibility_matrix.xml` exige `btvserver` y `tvsystem.tvserver`.
- Referencian `vendor.aw`/`tvserver`/`homlet`: `framework.jar` (27 MB) y `services.jar` (14 MB) **modificados por Allwinner**, más `com.softwinner.tv.jar`, `softwinner.audio.jar`, `awbms.jar`, y APKs: `SystemUI`, `TvSettings` (en system_ext), `AwTvVolume`, `AwSource`, `AwLiveTv`, `VideoInputService`, `TvdVideo`, `DragonBox/Att/AgingTV`, `CloseDialog_L010`, `LatinIME_Hdi_Bzi`.
- **Implicación clave**: gran parte de las funciones del proyector (entrada de señal, TvSettings, volumen, trapecio/imagen) cuelgan de parches de Allwinner en el framework Java y del `tvserver`. Un GSI/AOSP limpio **los pierde**: habría que portar esos parches (framework.jar/services.jar/jars `softwinner`) a la versión nueva, o reescribir en apps los accesos HIDL a `tvserver`/`pqcontrol`. Es el mayor coste real de subir de versión, mayor que los HALs estándar.

### RAM
- `MemTotal` 960.908 kB (≈ 938 MiB), MemAvailable ~389 MB y MemFree 55 MB con el launcher puesto; zram 864 MB de swap, CMA 24 MB.
- El firmware ya va como **`ro.config.low_ram=true`** (perfil Go), con `dalvik.vm.heapsize=256m`, lmkd con PSI y `zygote32`. Esto ya es el perfil que exigirían Android 12/13 Go en 1 GB.
- Android 14+ con GMS pesa más; sin GMS (nuestra ROM no lo lleva) sigue siendo posible con perfil low-RAM, pero con menos margen.

### Valoración provisional (datos de las tres fases)
| Android | HALs nivel 5 | Kernel 5.4 | GPU/gralloc | Framework Allwinner | RAM | Veredicto |
|---|---|---|---|---|---|---|
| 12 | ok | soportado | mapper 2.x ok | portar parches S | ok (low_ram) | **más viable** |
| 13 | ok | no soportado | mapper 2.x ok | portar a T | justo | experimento |
| 14 | ok | no soportado | riesgo mapper | portar a U | justo | arriesgado |
| 15 | no concl. | no soportado | riesgo alto | portar a V | justo | dudoso |
| 16 | deprecado | no soportado | riesgo alto | portar | justo | descartado |
