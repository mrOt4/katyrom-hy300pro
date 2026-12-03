---
tags: [target, hy300, android12tv, estado]
fecha: 2026-11-27
---

> Continúa en [[KatyROM-HY300PRO - 2026-12-03]].

# Estado y pendientes (cierre del 2026-11-27)

Punto de partida para retomar. Índice: [[HY300Pro]]. Historial: [[Plan - U-Boot nuevo y Android 12]], [[Paso 1 - Limitaciones por software (estatico)]] y [[Entrada HDMI en Android 12 TV - 2026-11-27]].

> [!todo] Lo siguiente (actualizado 2026-11-29)
> `system_a12tv_hdmi_audio.img` **ya está instalada** (vuelta atrás `system_a12tv_hdmi2.img`). La Switch OLED se ve y **se oye por el altavoz**; por Bluetooth no. **Instalada ahora:** `system_a12tv_hdmi_bt.img` (`d1766bb7…`), con el puente hacia Bluetooth (vuelta atrás `system_a12tv_hdmi_audio.img`). La Switch **se oye por los LP5, con algo de retardo**, y vuelve al altavoz al desconectarlos. Volumen por Bluetooth y cierre con los cascos puestos: **correctos**. **Fallo nuevo:** si el visor se cierra de golpe, la siguiente apertura sale en negro hasta reiniciar; **resuelto el 2026-12-02**: instalada y probada `system_a12tv_hdmi_liberar.img` (`71771987…`, vuelta atrás `system_a12tv_hdmi_bt.img`). Ver [[Entrada HDMI en Android 12 TV - 2026-11-27]].
>
> Las tablas «instalado» y «sin flashear» de abajo son del 27: ahora la instalada es la del arreglo del sonido (HDMI_AUDIO).

> [!warning] Precaución
> La suspensión con el mando **no está probada** en Android 12 TV: comprobar que se apagan la lámpara y el ventilador. Tampoco está probado el vigilante del ventilador durante la suspensión.

> [!todo] 2026-12-02: launcher en la ROM (instalada)
> `system_a12tv_launcher.img` (`19c272c8…`): launcher propio como escritorio y pantalla de trapecio. **Instalada y probada:** el trapecio funciona y la hora se corrige con el WiFi. Vuelta atrás `system_a12tv_hdmi_liberar.img`. Hora: activar el WiFi. Detalle: `logs/launcher_rom_build_20261202/`.

> [!todo] 2026-12-02: configuración inicial y tamaño de imagen (sin flashear)
> `system_a12tv_asistente.img` (`ec53cedb…`), comprobada en el PC. Vuelta atrás `system_a12tv_launcher.img`. Detalle: `logs/setup_asistente_20261202/`.

> [!todo] 2026-12-02: tema cyberpunk y explorador de archivos (sin flashear)
> Instalada `system_a12tv_asistente.img` (probada, funciona). Compilada `system_a12tv_neon.img` (`89dbebcb…`). Pendiente de decidir: parches de seguridad (tope público enero 2025) y cast. Detalle: `logs/cyberpunk_archivos_20261202/`.

> [!todo] 2026-12-02: parches, VLC, CastBay y visor (sin flashear)
> `system_a12tv_media2.img` (`aff9a5a2…`), comprobada en el PC. Incluye el tema cyberpunk. Vuelta atrás `system_a12tv_asistente.img`. No usar `system_a12tv_media.img`. Miracast descartado; probar AirScreen cuando haya Google Play. Detalle: `logs/parches_seguridad_20261202/`.

> [!todo] 2026-12-03: pendrive y formatos (instalada)
> `system_a12tv_media2.img` ya está instalada (CastBay OK), pero no detectaba pendrives: nuestro arranque forzaba el puerto a modo PC. `system_a12tv_usbfs.img` (`1814dc89…`) deja el puerto en modo memorias, monta exFAT y NTFS y añade "Conectar al PC (ADB)". Probado en el equipo: pendrive FAT32, fotos, VLC y modo PC. Faltan exFAT, NTFS e instalar un APK. Vuelta atrás `system_a12tv_media2.img`. Detalle: `logs/usb_fs_20261203/`.

> [!todo] 2026-12-03: Google Play mínimo y particiones Linux (instalada, arranca; falta registrar e iniciar sesión)
> `system_a12tv_gplay.img` (`12934cda…`) instalada. Vuelta atrás `system_a12tv_usbfs.img`. Detalle: `logs/gplay_20261203/`.

> [!todo] 2026-12-03: SmartTube preinstalado y limpiador (sin flashear)
> Play Store, Jellyfin y limpiador funcionan en el equipo. `system_a12tv_smarttube.img` (`865ab258…`) comprobada en el PC. Vuelta atrás `system_a12tv_gplay.img`. Detalle: `logs/smarttube_20261203/`.

## Qué hay instalado en el equipo
| Dato | Valor |
|---|---|
| Sistema | Android 12 TV (`aosp_tv_arm`, 32 bit, userdebug) |
| Imagen | `firmware/a12_test/system_a12tv_ventilador.img` |
| sha256 | `1d9e593a66975496c288f15e5ab9cced646efba4e5bcc204da1021d6ee20a813` |
| Build | `eng.root.20261127.184916` |
| Vuelta atrás | `system_a12tv_video.img` (`ef0b945c…`) |
| Respaldos (no borrar) | `firmware/a12_test/respaldo/` y `respaldo_a11_20261126_antes_1a_instalacion/` |
| U-Boot | el de fábrica |
| Recovery | propio v10 en `boot_a` |

## Preparado y sin flashear
| Dato | Valor |
|---|---|
| Imagen | `firmware/a12_test/system_a12tv_hdmi.img` |
| sha256 | `779e9353669bd3a3f270a303c41c9966cdb83afda98901a1b179768092a70067` |
| Build | `eng.root.20261127.200121` |
| Contenido | lo instalado más la entrada HDMI |
| Vuelta atrás | `system_a12tv_ventilador.img` |

Cómo flashear, probar y volver atrás: `logs/a12tv_hdmi_build_20261127/RESUMEN.md` del proyecto.

## Confirmado por el usuario
- Logo de arranque y animación propios.
- Imagen proyectada sin banda verde.
- Mando y trapecio manual.
- Altavoz, clics del menú y volumen.
- Bluetooth con los LP5: sonido, volumen y clics (a partir del 2.º o 3.º).
- WiFi.
- Vídeo H.264 1080p30 por hardware (896 y 901 fotogramas; 8 y 2 perdidos).
- Ventilador funcionando durante las pruebas largas.
- Vigilante del ventilador: aviso, retirada y apagado con fallo simulado.

## Hecho el 2026-11-27

### Volumen y audio
- Las curvas del vendor son planas; la intensidad la fija el HAL (`speaker_volume=` / `headphone_volume=`, 20 pasos). Parche `frameworks_base-volumen.patch`.
- Registros: `logs/a12tv_arranque_20261127/`, `logs/a12tv_volumen_20261127/`, `logs/a12tv_cascos_lp5_20261127/`.

### Vídeo
- Causa: `libui` de Android 12 reservaba el búfer en un formato y lo importaba como otro. Parche `frameworks_native-zvideo.patch`.
- Registro: `logs/a12tv_video_20261127/`.

### Resolución y límites de hardware
- Panel 1280x720 a 60 Hz. La entrada HDMI admite hasta 4K según el EDID de fábrica (no probado).
- CPU limitada a 1320 MHz por el grado del chip; GPU Mali-G31 hasta unos 700 MHz; 1 GB de RAM. No hay margen real para deslimitar sin tocar tensiones.
- Registro: `logs/limites_a12tv_20261127/`.

### Temperatura (vídeo de 20 min por modo, una pasada cada uno)
| | performance | schedutil |
|---|---|---|
| Reposo, CPU | 65,5 °C | 65,0 °C |
| Vídeo, media min 10-20 | 71,1 °C | 72,0 °C |
| Máximo | 71,8 °C | 72,6 °C |
| Fotogramas perdidos | 0 | 0 |

- **Decisión recomendada: dejar `performance`.** `schedutil` no enfría y gasta CPU. La propuesta anterior de que bajaría la temperatura era errónea.
- Protección térmica de la CPU activa (70 / 90 / 115 °C, recorte a partir de 90). El enfriamiento de la GPU definido en el DTB no queda enlazado (causa sin investigar). El recorte no llegó a actuar en las pruebas.
- Temperatura ambiente sin medir.
- Registros: `logs/a12tv_gobernador_20261127/`, `logs/a12tv_gobernador_control_20261127/`, `logs/a12tv_termica_20261127/`.

### Vigilante del ventilador (instalado y probado)
- Servicio dentro de `system_server`; solo lee `/sys/devices/platform/fan_ctrl/debug_fantrl`.
- Aviso por debajo de 47 pulsos/s (normal: unos 180-192) y apagado si no se recupera.
- Parche `frameworks_base-zventilador.patch`, propiedad `ro.hy300.fan_guard=true`.

| Prueba (`debug.hy300.fan_min`) | Resultado |
|---|---|
| Aviso y retirada | Correcto: aviso en español y desaparece al recuperarse |
| Apagado | Correcto: 6 s después del aviso; se apagan luz y ventilador |
| Arranque posterior | Motivo `shutdown,thermal,fan`, ajuste borrado, vigilante activo, ~192/s |

- No vigila durante el arranque ni con la pantalla apagada; si no puede leer el contador, no apaga.
- SELinux permisivo registra `avc denied` al leer el contador; en modo estricto haría falta una regla.
- Detalle: `logs/a12tv_ventilador_codigo_20261127/RESUMEN.md`.

### Entrada HDMI (compilada, sin flashear)
- Tres parches y unos 15 MB de archivos de fábrica; el vendor no se toca.
- Comprobada en el PC sin fallos. Imagen, temperatura, sonido y retardo sin probar.
- Detalle: [[Entrada HDMI en Android 12 TV - 2026-11-27]].

## Pendiente

### 1. Funciones del proyector
- [ ] **Entrada HDMI**: imagen y sonido comprobados con la Switch OLED; sin retardo apreciable (usuario); sonido por altavoz correcto, falta el sonido por Bluetooth, temperatura estable medida el 2026-12-02 (CPU ~74 °C, máximo 74,0; sin recorte); encuadre, colores y trapecio sobre HDMI correctos (2026-12-02), y dejar solo el puerto real (HW1).
- [ ] USB (en Android 12 faltan `fsck.exfat` y `ntfs-3g.probe` de fábrica).
- [ ] Enfoque motorizado (ver si esta unidad lo tiene).
- [ ] Suspender y despertar, con el ventilador.
- [x] Menú de trapecio en el launcher (2026-12-02).
- [x] Trapecio automático (2026-12-03, ver [[KatyROM-HY300PRO - 2026-12-03]]).
- [ ] Salida de auriculares (no hay con qué probar; el volumen podría quedar bajo si no se detecta el enchufe).
- [ ] Vídeo HEVC, VP9, HDR y 4K.

### 2. Aplicaciones
La ROM solo trae el escritorio de ejemplo de Android TV (`TvSampleLeanbackLauncher`).
- [x] Launcher propio, con acceso a la entrada HDMI (`AwLiveTv` no tiene icono).
- [ ] Google Play (comprobar que exista una versión que funcione en este equipo).
- [ ] Envío desde el móvil: CastBay incluido (AirPlay/DLNA); probar AirScreen con Google Play. Miracast descartado.
- [ ] Reproductor de vídeo.

### 3. ROM final
- [ ] Ajustes e idioma por defecto sin preguntas.
- [ ] Quitar diagnósticos (`hy300_diag`, clave de ADB incluida) y restos de emulador.
- [ ] Dejar fijo en el arranque el modo del USB (`persist.sys.usb0device`) y revisar `/oem` y parches de Allwinner por portar.
- [ ] Reglas SELinux si se pasa a modo estricto.
- [ ] Detalles: vídeo estirado ~1 % en vertical en las capturas, confirmar el parche de emparejado Bluetooth, error de enlazado de `libUtility.so`.

### 4. Seguridad y U-Boot
- [ ] Probar la restauración completa (`restore_total.py` nunca se ha ejecutado).
- [ ] U-Boot nuevo: no viable por ahora sin consola serie; queda la idea de consola por USB, sin probar.

## Compilar de nuevo
No toca el proyector; **sobrescribe** `aosp12/out/target/product/generic/system.img` (las imágenes quedan guardadas en `firmware/a12_test/`). Desde la raíz del proyecto:

```fish
podman run --rm --name hy300-aosp12-tv --network=none -v $PWD/aosp12:/src -v $PWD/tools/aosp12_build:/scripts:ro hy300-aosp12 bash /scripts/build_tv.sh > logs/aosp12_build_tv.log 2>&1
```
