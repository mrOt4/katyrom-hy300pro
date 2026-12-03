---
tags: [hy300, android12tv, hdmi]
fecha: 2026-11-27
estado: 2026-11-29 instalada system_a12tv_hdmi_audio; la Switch se oye por el altavoz; instalada system_a12tv_hdmi_bt; la Switch se oye por altavoz y por Bluetooth (con algo de retardo)
---

# Entrada HDMI en Android 12 TV

Relacionado: [[Estado y pendientes - 2026-11-27]] · [[HY300Pro]].

> [!info] Dónde está (2026-11-29)
> `system_a12tv_hdmi_audio.img` (`9dda562a…`) **está instalada**; vuelta atrás `system_a12tv_hdmi2.img`. Con la Nintendo Switch OLED en HDMI1 se ve (1080p60) y **se oye por el altavoz recién arrancado**. Por los LP5 (Bluetooth) **no se oye**: Android 11 creaba un puente de audio que falta portar (`logs/a12tv_hdmi_bt_analisis_20261129/`).

## 2026-12-02: encuadre, colores y trapecio

Se ve entero y con colores correctos; con el trapecio al 80 % la imagen HDMI se encoge y vuelve, limpia y sin bandas (usuario).

## 2026-12-02: temperatura con el visor

20 min con la Switch: estable en CPU ~74 °C y GPU ~73 °C desde el minuto 13; máximo 74,0 °C; sin recorte; ventilador ~189/s. Registro: `logs/a12tv_hdmi_temperatura_20261202/`.

## 2026-12-02: arreglo de la pantalla negra, compilado

- `TvInputService.Session.release()` llama a `onSetSurface(null)` antes de `onRelease()`.
- `system_a12tv_hdmi_liberar.img` (`71771987…`); comprobada en el PC (81 OK, 0 fallos; simulación de flasheo OK).
- **Instalada y probada:** tras cerrar de golpe, la segunda apertura muestra la Switch (usuario). Vuelta atrás: `system_a12tv_hdmi_bt.img`.
- Registro: `logs/a12tv_hdmi_liberar_build_20261202/`.

## Prueba de volumen por Bluetooth: correcta

Tras reiniciar, la imagen se ve y el volumen del mando cambia en los LP5 (usuario; índice 20 → 8 → 16 en el registro). El cierre con Inicio dejó la captura detenida. Tras cerrar, los clics del menú se oyen en los LP5. Sin probar: segunda apertura sin reiniciar.

## 2026-11-29: pantalla negra al abrir el visor por segunda vez

> [!bug] Causa encontrada, sin arreglar en la imagen
> Si el visor se cierra de golpe (aquí, `force-stop` del guion de prueba), Android no llama a `onSetSurface(null)` y el servicio de fábrica no detiene la captura. La siguiente apertura reutiliza la ventana vieja (`NWS: repeat init`, `Error dequeueing IO output buffer`) y sale negra.

- El equipo estaba sano: CPU ~61 °C, ventilador 189/s. El volumen por Bluetooth quedó sin probar.
- Con cierre normal (`onSetSurface: surface: null`) la segunda apertura capturó bien en una prueba anterior.
- Mismo riesgo si el visor falla o se cierra por falta de memoria. Se recupera al reiniciar (sin probar aún en este caso).
- Arreglo propuesto: `TvInputService.Session.release()` debe llamar a `onSetSurface(null)` antes de `onRelease()` si queda superficie.
- El guion `probar_bt.sh` ahora envía Inicio antes de cerrar (sin probar).
- Registro: `logs/a12tv_audio_bt_flash_20261129/RESUMEN.md`.

## 2026-11-29: sonido del HDMI por Bluetooth (funciona, con retardo)

- Prueba de 2 min con la Switch y los LP5: **se oye por los cascos, con algo de retardo** (usuario). Al desconectarlos vuelve al altavoz y al reconectar vuelve a los cascos. Sin cierres; CPU 51 → 62 °C.
- Retardo: el sistema estima ~270 ms en la salida Bluetooth (no medido); el puente añade pocas decenas de ms.
- Las desconexiones las hizo el usuario: sin cortes.
- Volumen: el usuario dice que cambió, pero Android no registra cambios con teclas (queda por repetir). Sin probar: cerrar el visor con los cascos puestos.
- **Instalada**; arranca al escritorio sin cierres, ventilador ~185/s, CPU 48 °C a los 90 s (`logs/a12tv_audio_bt_flash_20261129/`).
- Imagen `firmware/a12_test/system_a12tv_hdmi_bt.img` (`d1766bb7…`, build `eng.root.20261129.075143`); vuelta atrás `system_a12tv_hdmi_audio.img`.
- Parche `frameworks_base-zzzzzaudio-bt.patch` y `ro.hy300.audio.hdmi_bt=true`.
- Funcionamiento: solo con la entrada HDMI en pantalla y cascos A2DP, se envía `audio_devices_out_active=AUDIO_A2DP` y se crea el puente `Built-In Mic` → Bluetooth; al cerrar o desconectar vuelve al altavoz.
- PC: 81 OK, 0 fallos; solo cambian `services.jar` y `build.prop`; simulación de flasheo OK.
- **Sin probar:** si Android 12 acepta el puente, volumen por Bluetooth, retardo y vuelta al altavoz.
- Registro: `logs/a12tv_audio_bt_build_20261129/`.

## 2026-11-29: Switch OLED, imagen sí, sonido no

- Puerto físico: **HW1**. HW2 y HW3 no existen en el equipo.
- Visor 3 min: CPU 56 → 68 °C, ventilador ~190/s; surfaceflinger 34 % y `awtvinputservice` 19 %. A los 13 min: CPU 74,0 °C y GPU 73,0 °C (más que con vídeo).
- Las dos capturas de pantalla salieron vacías.
- Sin sonido, tampoco con el volumen a 20.
- **Causa probable:** el audio HDMI llega al códec por I2S y esa ruta solo se aplica al sonar algo de Android o con `audio_devices_out_active=AUDIO_SPEAKER`. Android 11 envía esa orden al arrancar; Android 12 TV no, y en este arranque no había sonado nada.
- **Causa confirmada:** tras oír los clics de Ajustes y reabrir el visor, la Switch **se oye**.
- **Parche:** `frameworks_base-zzzzaudio-salida.patch` y `ro.hy300.audio.output_route=true`. Envía la salida activa al arrancar, con los auriculares y al reiniciarse el audio. Compilado y comprobado en el PC (81 OK, 0 fallos; solo cambian `services.jar` y `build.prop`; simulación de flasheo OK). Registro: `logs/a12tv_audio_salida_build_20261129/`. Siguiente (con permiso): flashear y probar con la Switch, también con los LP5.
- Detalle: `logs/a12tv_hdmi_flash2_20261129/RESUMEN.md`.

## 2026-11-29: segundo flasheo, entradas registradas

- Flasheo con `actualizar` correcto; sin cierres; ventilador ~188/s; CPU 56 °C al minuto de arrancar.
- `dumpsys tv_input`: `HdmiInputService/HW1`, `HW2` y `HW3`.
- Aviso `Unknown URL content://android.media.tv/channel` antes de desbloquear el usuario: la entrada se registra igual, pero no se crean los canales ficticios (sin probar si afecta al visor).
- Vuelta atrás: `system_a12tv_hdmi.img` o `system_a12tv_ventilador.img`.
- Detalle: `logs/a12tv_hdmi_flash2_20261129/RESUMEN.md`.

## 2026-11-29: flasheo y primer fallo

- Flasheo con `actualizar` correcto. Escritorio visible, ventilador vigilado, reposo CPU 45,4 °C, sin cierres.
- Error: `No android.media.tv.input meta-data found for com.softwinner.vis.HdmiInputService`.
- Causa: la aplicación de fábrica consulta su servicio sin `GET_META_DATA`. Android 11 rellenaba los metadatos siempre; Android 12, solo si se piden.
- Corrección: `frameworks_base-zzzhdmi-metadatos.patch` (`TvInputInfo.Builder` los pide si faltan).
- **Compilada y comprobada en el PC**, sin flashear: `system_a12tv_hdmi2.img` (`a4ba4c96…`), 0 fallos, en `framework.jar` solo cambia ese método. Registro: `logs/a12tv_hdmi_build_20261129/`.
- Siguiente (con permiso): flashear, mirar `dumpsys tv_input` y probar con la Switch.
- Detalle: `logs/a12tv_hdmi_flash_20261129/RESUMEN.md`.

Detalle en el proyecto: `logs/a12tv_hdmi_analisis_20261127/RESUMEN.md` (análisis) y `logs/a12tv_hdmi_build_20261127/RESUMEN.md` (implementación y cómo retomar).

## Causa de que no funcionara

El evento HDMI del fabricante (`TvInputEvent`) mide **92 bytes**; el de Android 12 TV, **56**. Se perdían los datos de señal y no se atendían los eventos 9 (señal) y 10 (conexión).

## Cómo funciona

1. `tvserver` (vendor) detecta cable y señal.
2. `tv_input.ares.so` (vendor) avisa al framework y selecciona la fuente.
3. El framework emite `TIF_HOTPLUG_CHANGE` y `TIF_SIGNAL_CHANGE`.
4. `VideoInputService` crea la entrada `com.softwinner.vis/.HdmiInputService/HW<id>` y activa `hdmi_input` en el audio.
5. `libhdmi_jni.so` captura y copia cada fotograma a un `Surface` normal.
6. `AwLiveTv` es el visor.

Como la imagen es una capa de búferes normal, el trapecio debería afectarle (sin probar).

## Cambios hechos

| Parche (`tools/aosp12_build/patches/`) | Qué hace |
|---|---|
| `hardware_interfaces-hdmi.patch` | Evento de 92 bytes, tipos 9 y 10, hash en `current.txt` |
| `frameworks_base-zzhdmi.patch` | `TvInputHal` (JNI y Java) y `ActivityManagerService`: difusiones de fábrica; un flujo sin banda lateral cuenta como éxito |
| `frameworks_native-zzhdmi.patch` | Constructor `Surface(igbp, bool)` en `libgui` |

Archivos de fábrica (`tools/aosp12_build/hy300/hdmi/system/`, unos 15 MB): 10 bibliotecas, `com.softwinner.tv` (jar y xml), `VideoInputService` (priv-app), `AwLiveTv`, la biblioteca VNDK 30 `android.hardware.tv.input@1.0.so`, la lista de permisos y la desactivación de la entrada CVBS. `AwSource` no hace falta.

## Imagen nueva

| Dato | Valor |
|---|---|
| Archivo | `firmware/a12_test/system_a12tv_hdmi.img` |
| Bytes | 983773184 (máximo 1297350656) |
| sha256 | `779e9353669bd3a3f270a303c41c9966cdb83afda98901a1b179768092a70067` |
| Vuelta atrás | `system_a12tv_ventilador.img` (la instalada, `1d9e593a…`) |

## Comprobado en el PC

- [x] Compilación correcta.
- [x] Tamaño y `e2fsck`.
- [x] Archivos de fábrica: contenido, permisos, etiquetas y enlaces.
- [x] Evento de 92 bytes en las dos bibliotecas.
- [x] Código nuevo presente y símbolo `Surface` exportado.
- [x] 0 símbolos sin resolver en las bibliotecas de fábrica.
- [x] Diferencias frente a la instalada: las esperadas.
- [x] Simulación de flasheo.

## Sin verificar

Arranque, imagen, temperatura (copia por CPU y composición por GPU en cada fotograma), retardo, HDCP, sonido (sobre todo por Bluetooth), CEC y Miracast (`ParsedMessage`).

## Siguiente (cada paso con permiso)

1. Flashear en modo FEL con `a12_prueba.py:actualizar` (conserva datos).
2. Sin cable: comprobar arranque, ventilador, paquetes nuevos y `dumpsys tv_input`.
3. Conectar la Nintendo Switch OLED (dock, cargador y cable HDMI). Buscar `HY300:` en logcat.
4. Abrir el visor: `adb shell am start -n com.softwinner.awlivetv/.MainActivity --es input_source HDMI1`.
5. Medir temperaturas. Propuesta: parar si la CPU pasa de 85 °C.

`AwLiveTv` no tiene icono de lanzador: la entrada en el escritorio queda para el launcher propio.
