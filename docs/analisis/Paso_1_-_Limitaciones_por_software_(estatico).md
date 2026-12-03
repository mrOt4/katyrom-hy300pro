# Paso 1: ¿está el hardware limitado por software? (análisis estático)

Fecha: 2026-11-24. Fuente: `vendor_boot_a` (DTB de 67 KB, `compatible = "allwinner,tv303", "arm,sun50iw12p1"`) y `firmware/actual_sistema` (props, rc, fstab). Solo lectura; no se tocó el proyector. Enlaza con [[Analisis - OTA, tienda, launcher y ramdisks]].

## Qué dice el firmware (evidencia)

| Área | Hallazgo | ¿Limitación? |
|---|---|---|
| CPU | OPP del DTB: 672, 792, 1008, 1104, 1200, 1296, 1320, 1392, 1416, 1512 MHz (4×A53). Las tensiones del DTB dependen del "bin" del chip. | Sin recorte aparente: el techo es 1512 MHz. **Falta confirmar la frecuencia real en caliente** (cpufreq en vivo). |
| GPU | Mali (`arm,mali-midgard`) con OPP 150, 174, 200, 232, 300, 348, 600, 700 MHz. Hay `mali-simple-power-model` y `ipa_dvfs` enlazado a `gpu_thermal_zone`. | Techo 700 MHz; la gobernanza térmica IPA puede bajarlo. Verificar en vivo. |
| Térmica | CPU: trip pasivo a **70 °C** y **90 °C**, crítico **115 °C**. | El primer trip a 70 °C es conservador para un proyector con poca ventilación: probable causa de throttling. Candidato a ajustar (requiere DTB propio). |
| Memoria | 1 GB RAM. Reservas en el DTB: bl31 1,5 MiB, optee 1 MiB, `mipsloader` (coprocesador de vídeo/TV) 40,3 MiB, `decd` 0,1 MiB, `cpu_comm` 5 MiB: **≈ 48 MiB** (puede haber más por CMA/ION, no medido). | Normal. La RAM es el factor limitante real. |
| zram | `vendor/etc/fstab.nswap`: zram `lz4` al **75 %**; `wswap` 90 % + 256 MB backing; `bswap` en partición `swap`. `init.ram.rc`: `swappiness=120`, 3 streams. | Ajuste razonable para 1 GB; qué variante usa realmente el equipo está por confirmar. |
| Gestor de procesos | `awbms_config`: `limit: 12`, `memoryLimit: 450`, lmk propio desactivado; `ro.lmk.use_psi=true`, `ro.config.max_starting_bg=8`. | Mata en segundo plano pronto; puede percibirse como "limitación". Ajustable. |
| ART | `dalvik.vm.usejit=true`, perfiles JIT, `appimageformat=lz4`, `dex2oat-Xmx=512m`. | Estándar. Posible mejora: compilación `speed-profile` forzada. |
| Debug | `persist.debug.logcat.enable=true`, `persist.debug.kernel_log.enable=true`, `persist.sys.bootevent=true`, `strictmode.disable=1`. | Logging activo en producción consume I/O/CPU: candidato a apagar. |
| Seguridad | `androidboot.selinux=permissive` en el cmdline de `vendor_boot`. | No es límite de rendimiento; riesgo de seguridad. Verificar `getenforce`. |
| Imagen | Props de keystone (`persist.display.keystone_*`, alias scale 4, edge 20), `persist.vendor.overscan.main`. El panel de referencia de `cleanyourtv` es **1280×720**. | La resolución nativa de 720p es un límite de **hardware/producto**, no demostrado como software. |

## Conclusión provisional
- No se ha encontrado un recorte explícito de frecuencias en el DTB. Las limitaciones **probables** son de **política**: umbral térmico a 70 °C, gestor `awbms` agresivo, logging activo y la RAM de 1 GB.
- Nada de esto está confirmado: el DTB muestra lo permitido, no lo que el kernel hace en ejecución.

## Pendiente (requiere el proyector, solo lectura, con tu confirmación)
Con `adb -s <SERIAL>` y verificación del modelo antes: `scaling_available_frequencies`, `scaling_max_freq`, governor, `cpuinfo_max_freq`, temperaturas de `thermal_zone*`, `cat /proc/meminfo`, `swapon`, `getenforce`, `dumpsys display` (modos), `getprop` completo ya guardado. Con ello se confirma o se descarta lo anterior.

## Pendiente (sin proyector)
- Revisar `init.sun50iw12p1.rc` y `init.ram.rc` completos (governors, I/O scheduler, readahead).
- Revisar módulos del kernel (`google-ve.ko`, `sunxi-ve.ko`) y el servicio de keystone/MEMC.
- Comparar con T08 y con Tenkai (hilo de XDA devuelve 403; necesito que pegues el texto).


---
## Actualización: lecturas en vivo (2026-11-24, solo lectura, modelo verificado = HY300Pro)
Log: `logs/lectura_viva_hy300_20261124.log`.

| Dato | Valor en vivo | Lectura |
|---|---|---|
| Kernel | Linux 5.4.99 `armv7l` (compilado 2025-01-17) | Userspace de 32 bits confirmado |
| CPU frecuencias | 672, 792, 1008, 1104, 1200, **1320 MHz**; `cpuinfo_max_freq=1320000` | **El DTB admite hasta 1512 MHz, el sistema solo ofrece 1320**: límite real de ≈13 %. Causa por determinar (bin del chip o kernel); no se puede decir que sea "de software" todavía |
| Governors | conservative, ondemand, userspace, powersave, performance, schedutil | Hay margen de ajuste (`scaling_governor` y `scaling_max_freq` no son legibles sin root) |
| Térmica | CPU 61,0 °C y GPU 61,4 °C **en reposo con carga 1,3**; `cooling_device0 thermal-cpufreq-0` (5 estados), `cooling_device1 thermal-devfreq-0` (3 estados), sin throttling en ese momento | A 61 °C el primer trip (70 °C) está cerca: es lo primero que limitará bajo carga sostenida |
| GPU | Solo aparece devfreq de `1c0e000.ve` (motor de vídeo: 300/400/576/600 MHz, `userspace`); la GPU Mali no es visible sin root | GPU sin verificar |
| RAM | MemTotal 960.908 kB, **MemFree 55 MB, MemAvailable 389 MB**, CMA 24 MB (libre 0) | Presión de memoria: es el cuello de botella real |
| zram | **864.812 kB** (≈90 %, variante `wswap`), **344 MB en uso**, `swappiness=150` (no 120 como en `init.ram.rc`; algo lo cambia después) | Mucho swap comprimido ⇒ CPU gastada en comprimir |
| SELinux | **Permissive** (confirmado) | Seguridad desactivada en producción |
| Pantalla | 1280×720, densidad 240 | 720p físico |
| I/O | scheduler `mq-deadline`, `read_ahead_kb=128` | Estándar |

### Conclusión revisada
1. Hay **un límite de CPU a 1320 MHz** frente a los 1512 MHz del DTB (causa abierta).
2. La **RAM de 1 GB con zram al 90 % y ~345 MB intercambiados** es el principal freno a la fluidez: aquí el debloat sí ayuda directamente.
3. El proyector corre con **SELinux permisivo**.
4. El techo térmico de 70 °C es plausible como limitador bajo carga, sin evidencia medida aún.

### Siguiente
- Mirar `dtbo_a` y el kernel para saber por qué el OPP se corta en 1320 MHz.
- Medir bajo carga (con confirmación): frecuencia y temperatura durante vídeo.


---
## Actualización 2: dtbo, carga y ventilador (2026-11-24)
Logs: `logs/carga_hy300_20261124.log`, `logs/sensores_hy300_20261124.log`. Todo de solo lectura en el proyector (4 bucles de CPU 75 s sin escribir en disco; modelo verificado antes).

### dtbo_a
Tres overlays de **prueba** (`soc_type1 = "dtbo_test1"`, etc.): no cambian frecuencias ni térmica. No es la causa del tope de CPU.

### Tope de 1320 MHz: explicado por el DTB
En `cpu-opp-table` (`allwinner,sun50i-operating-points`, `nvmem-cell-names = "speed"`) cada OPP tiene tensiones por **bin de silicio** (`opp-microvolt-0x000a0042`, etc.). 1392/1416/1512 MHz solo se definen para algunos bins; el chip de esta unidad (lectura del eFuse "speed") queda en uno que llega hasta 1320 MHz. Es un límite **de binning del chip**, no un recorte arbitrario de software. Forzar más frecuencia exigiría overvoltage sin datos del fabricante: **no recomendable**. (El valor exacto del bin no se pudo leer sin root: sin confirmar.)

### Medición bajo carga (4 hilos al 100 %, 75 s)
| t | CPU °C | GPU °C | frecuencia | cooling states |
|---|---|---|---|---|
| 0 s | 61,0 | 63,1 | 1320 MHz | 0 / 0 |
| 30 s | 66,6 | 70,1 | 1320 MHz | 0 / 0 |
| 50 s (pico) | 69,6 | 72,4 | 1320 MHz | 0 / 0 |
| 70 s | 68,6 | 71,5 | 1320 MHz | 0 / 0 |
| +20 s reposo | 63,5 | 62,0 | – | – |

- **Sin throttling**: la frecuencia se mantuvo en 1320 MHz y los estados de enfriamiento en 0. El pico de CPU (69,6 °C) quedó a 0,4 °C del primer trip (70 °C), así que una carga más larga sí podría activarlo. Con la carga sintética no se vio.
- El SoC se calienta poco por sí mismo (+7 °C con carga máxima) pero **en reposo ya está a 61 °C**: indica un interior de la carcasa caliente, coherente con tu hipótesis de la lámpara.
- `thermal_info_config.json` (HAL 2.0): CPU umbral "hot" 75 °C, 85 °C, crítico 115 °C; GPU 85/110 °C. La política es `power_allocator` (IPA).

### Ventilador y sensores
- **No hay sensor de lámpara ni de PCB legible**: `hwmon0/1` son `virtual_ac` (4 °C fijo, "ambient"), no sensores reales. Las únicas temperaturas útiles son CPU y GPU.
- Hay un driver propio `fanctrl-gpio` (`CONFIG_FAN_CTRL_GPIO=y`) con el nodo `/sys/devices/platform/fan_ctrl/` (`debug_fantrl`, `usba_sw`, ambos **world-writable**). DT: `fan_ctrl` con 1 GPIO (`fanctrl-gpios`) y `usba_sw-gpios`; el nodo `pwm-fan` con 255 niveles existe pero está `disabled`. Cadenas del kernel: "**pcb temp hight, pull up fan speed pcb_temp=%d**", `adjust_fan_temp`, `fan_speed_level`, `fan_auto_ajust`: el kernel sube el ventilador según una temperatura de PCB que **no está expuesta** a Android.
- **`debug_fantrl` cambió de 44 a 105 durante la sesión**, y el log de audit muestra que lo escribe `system_server` (`android.ui`) con SELinux permissive. `services.jar` contiene la clase `android.htc.fanctrl` y la propiedad `persist.sys.htc_fanctrl` (valor actual `0`), además de `persist.sys.t08_fan_series=1` y `sys.start_fan_fun=1`.
- ⚠️ Consecuencia: **pasar SELinux a enforcing sin una regla para `sysfs` de `fan_ctrl` rompería el control del ventilador**. Esto explica en parte por qué el firmware va en permissive.

### Cómo bajar temperaturas (hipótesis ordenadas, ninguna aplicada)
1. **Físico**: la lámpara/LED y el flujo de aire dominan. Limpiar filtros/rejillas, no tapar entradas, usar el modo de brillo bajo de la lámpara si existe.
2. **Ventilador** (mayor palanca): decodificar la clase `android.htc.fanctrl` en `services.odex` para entender la escala de `debug_fantrl` (¿valor alto = más rápido?) y qué temperatura usa. Con eso se podría subir la curva en nuestra ROM mediante un servicio propio de init (el atributo es escribible por cualquiera). **No escribir en él en vivo sin entenderlo**: puede apagarlo.
3. **Software**: debloat y menos swap bajan la carga de CPU (unos pocos °C del SoC, no de la lámpara); gobernador `schedutil`/`ondemand`; quitar logging.
4. **No hacer**: subir los trips térmicos (no baja temperatura) ni forzar >1320 MHz.

### Pendiente
- Decodificar `android.htc.fanctrl` (services.odex/vdex: sin `baksmali` local; opciones: REA con herramientas de dex, o extraer el dex del vdex).
- Medir temperatura con vídeo real reproduciéndose (carga típica), no solo CPU.
- Localizar el sensor de PCB/lámpara (MCU o ADC) para ver si existe lectura.


## Actualización 3 - Lógica del ventilador (estático)
- `services.jar` (`PhoneWindowManager$30`, cada 1,8 s) lee `/sys/devices/platform/fan_ctrl/debug_fantrl`, lo pone a 0 y, si queda < 85 durante 4 sondeos seguidos, emite el broadcast `android.htc.fanctrl`.
- Lo recibe `com.htc.closedialog` (`BootReceiver`) y muestra el diálogo "Obnormal fan operation, the projector will be shutdown".
- Por tanto `debug_fantrl` es **realimentación del ventilador** (contador/tacómetro), no una consigna de velocidad; el sistema es un vigilante de fallo de ventilador.
- CloseDialog también gestiona `com.htc.tempHigh/tempFail/fanError/highThemp` (aviso de apagado por temperatura); el emisor de tempHigh/tempFail no está en services.jar (pendiente: DragonBox/nativo/MCU).
- La curva real (`adjust_fan_temp`, sensor de PCB) vive en el kernel; Android no ve la temperatura de PCB/lámpara.
- Decisión ROM: conservar CloseDialog_L010 y las propiedades `persist.sys.t08_fan_series`, `sys.start_fan_fun`; no escribir `debug_fantrl`/`usba_sw`. Reducir calor solo vía límites de frecuencia/gobernador.
- Detalle: `logs/ventilador_logica_20261124.md`.


## Actualización 4 - Android 12 TV (2026-11-27, solo lectura)
Detalle: `logs/limites_a12tv_20261127/RESUMEN.md`.

- **Resolución:** panel 1280×720 a 60 Hz (hardware). La entrada HDMI declara 1080p60 como preferido y hasta 4K (EDID de fábrica), y se muestra a 720p. Sin probar con una fuente.
- **CPU:** 1320 MHz es el techo del grado del chip (`0x000a0042`, leído en dmesg). No forzar.
- **GPU:** el kernel indica 700 MHz sin escalado, igual en A11 y A12 TV; reloj real sin leer.
- **Térmica (corrige la conclusión anterior):** el frenado de CPU/GPU cuelga del punto de 90 °C, no del de 70 °C.
- **En A12 TV la CPU nunca baja de 1320 MHz:** el servicio de energía de Allwinner espera el modo 30 (arranque completado), que solo envía el framework de fábrica. Arreglo propuesto, sin probar.
- **En A12 TV falta el aviso/apagado por fallo de ventilador** (CloseDialog_L010 y el código de `services.jar`).
- **En A12 TV la entrada HDMI no tiene aplicación** (`dumpsys tv_input` sin entradas).


## Actualización 5 - Prueba de schedutil y temperatura (2026-11-27, Android 12 TV)

Cambio temporal del gobernador con `adb root`, devuelto a `performance` y permisos retirados. Detalle: `logs/a12tv_gobernador_20261127/RESUMEN.md`.

| Fase | CPU máx/estable | Frecuencia |
|---|---|---|
| Reposo 3 min, performance | 64,8 °C | 100 % a 1320 MHz |
| Reposo 3 min, schedutil | 65,0 °C | 48 % a 672, 49 % a 1320 |
| Vídeo 1080p30 20 min, schedutil | ~72 °C (máx 72,6) | 49 % a 672, 48 % a 1320 |

- 36026 fotogramas, 0 perdidos, sin recorte térmico, ventilador constante (~191/s). GPU a 696 MHz, motor de vídeo 432 MHz.
- schedutil **no bajó la temperatura en reposo**. Falta el control del vídeo con `performance`.
- El hilo `sugov:0` consumió ~25 % de un núcleo (una sola muestra; ~57 cambios de frecuencia por segundo).
- Consecuencia: no incluir el envío del modo 30 como mejora de temperatura hasta tener el control.


### Control con `performance` (mismo vídeo de 20 min, sin root)

| | performance | schedutil |
|---|---|---|
| Vídeo min 10-20, media CPU | 71,1 °C | 72,0 °C |
| Máximo CPU | 71,8 °C | 72,6 °C |
| Fotogramas perdidos | 0 | 0 |
| sys en `top` (una muestra, de 400 %) | 29 % | 63 % |

Una pasada por modo y ambiente sin medir. Conclusión: schedutil no enfría; **se deja `performance`**. Pendiente: comprobar con root (solo lectura) que `thermal_zone0/mode` está `enabled`.


### Protección térmica en marcha (lectura con root, 2026-11-27)

- CPU: `thermal_zone0` `enabled`, recorte enlazado en el punto de 90 °C; crítico 115 °C. No depende del modo 30.
- GPU: el mapa de enfriamiento del DTB **no queda enlazado** (`thermal-devfreq-0` sin zona). Corrige la actualización 4. Causa sin investigar.
- Detalle: `logs/a12tv_termica_20261127/RESUMEN.md`.

## Actualización 6 (2026-11-27): vigilante del ventilador escrito

- Android 12 TV no traía aviso ni apagado por fallo del ventilador. Escrito como servicio dentro de `system_server`: solo lee el contador, avisa si baja de 47 pulsos/s (lo normal son unos 192) y apaga si no se recupera (unos 14-16 s desde la parada).
- Parche `tools/aosp12_build/patches/frameworks_base-zventilador.patch` y propiedad `ro.hy300.fan_guard=true`.
- **Estado: sin compilar, instalar ni probar.** El parche solo se ha aplicado sobre copias temporales.
- Detalle, límites y prueba simulada: `logs/a12tv_ventilador_codigo_20261127/RESUMEN.md`.
