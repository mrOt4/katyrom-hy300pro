---
tags: [hy300, framework, allwinner, portado]
fecha: 2026-11-25
---
# Alcance de los parches de Allwinner en el framework (Android 11)

Hub: [[HY300Pro]]. Contexto: [[Paso 2b - Compatibilidad del vendor con Android nuevo]]. Análisis estático (dexdump) sobre `firmware/actual_sistema/system/framework/*.jar`; salidas en `firmware/analisis_fw_aw/` (listas `classes_*.txt`, dex extraídos). Requisito del usuario: **no se puede perder ninguna funcionalidad del proyector**.

## Resumen
- `framework.jar` (19.116 clases) y `services.jar` (8.459) casi no añaden paquetes propios: todo cuelga de las rutas AOSP (`android.*`, `com.android.*`). Sin un AOSP 11 de referencia no se puede dar un diff exacto; lo siguiente son los puntos de modificación **localizados por cadenas y clases**.
- La mayor parte de la lógica Allwinner está en **bibliotecas separadas** (portables), no dentro del framework: `com.softwinner.tv.jar`, `softwinner.audio.jar`, `awbms.jar`.

## Piezas y qué hacen
| Pieza | Dónde | Qué es | Portabilidad |
|---|---|---|---|
| `android.os.PrjScreen` | `framework.jar` | API del proyector: `get/set_auto_focus`, `get/set_auto_keystone`; usa `/sys/devices/platform/motor_ctr/` (módulo `motor-control.ko`) | Clase pequeña y autocontenida: se puede portar a otra versión (o sustituir por llamadas directas a sysfs desde una app privilegiada) |
| `KEYCODE_PRJ_KEYSTONE` y `persist.sys.tpryxcrt` | `framework.jar` (KeyEvent y ajustes) | Tecla dedicada de trapecio y propiedad de configuración | Parche en `KeyEvent`/keylayout: portable, mínimo |
| `android.aw.IBackgroundManager` / `BackgroundManager` | `framework.jar` + `awbms.jar` | Gestor de procesos en segundo plano de Allwinner (memoria/hilos, `awbms_config`, lmkd_whitelist) | Es opcional: lmkd + low_ram hacen casi lo mismo; sustituible |
| `com.softwinner.tv.jar` (`<library>` en `/system/etc/permissions/com.softwinner.tv.xml`) | biblioteca compartida | `AwTvSystemManager`, `AwTvSourceManager`, `AwTvDisplayManager`, `AwTvAudioManager`..., clientes HIDL de `tvserver` y `btvserver` | **Portable tal cual** si se mantienen los HALs `vendor.aw.*` (están en el vendor) |
| `softwinner.audio.jar` | biblioteca compartida | audio: EQ/GEQ, cliente `tvserver` | Igual |
| `com.softwinner.Multiir` y `Gpio` | `services.jar` | modo ratón del mando (`enterMouseMode`, `reportMouseKeyEvent`), escritura de GPIO | Parche en `system_server`: hay que reaplicarlo en la ROM nueva |
| `TvWindowManager`, hooks en `PhoneWindowManager` (`interceptKeyBeforeDispatching`, `onSystemUiStarted`) | `services.jar` | intercepta teclas del proyector (arranque de `com.kangyunzn.projector`, `awlivetv`, `awsource`, `TvdFileManager`), cadena `---cjs0617---start com.kangyunzn.projector` | Parche en `system_server`: hay que reaplicarlo |
| HALs `vendor.aw.homlet.tvsystem.tvserver@1.0` (ITvServer), `vendor.aw.hardware.btvserver@1.0`, `vendor.aw.hardware.pqcontrol` | `vendor` | señal, HDMI-in, calidad de imagen (PQ, MEMC) | Se quedan en el vendor; el product los exige en su matriz |

## Qué hay que conservar/portar para no perder funciones (lista de control)
1. Trapecio (keystone) manual/auto y enfoque motorizado: `PrjScreen` + `motor_ctr` + tecla `KEYCODE_PRJ_KEYSTONE` + app de ajustes del proyector.
2. Entrada de señal (HDMI-in, AV): `tvserver`/`btvserver` + `AwSource`, `VideoInputService`, `TvSettings`.
3. Imagen/MEMC/modos de imagen: `pqcontrol`, `AwTvDisplayManager`.
4. Audio (EQ, salida): `softwinner.audio.jar`, `AwTvVolume`.
5. Mando IR y modo ratón: `multi_ir` + parche `Multiir` en `system_server` + keylayouts.
6. Ventilador/térmica: propiedades `persist.sys.t08_fan_series` y servicios (ver [[Paso 1 - Limitaciones por software (estatico)]]).
7. Batería/DC, señal y launcher: el launcher nuevo debe reimplementarlas ([[Analisis - OTA, tienda, launcher y ramdisks]]).

## Siguientes pasos de este análisis (aún no hechos)
- Obtener un AOSP 11 de referencia (`android11-release`) para un **diff real** de `framework.jar`/`services.jar` y saber cada línea tocada.
- Revisar la capa de `PrjScreen` (¿escribe directo en sysfs o pasa por un servicio?) y el `smali` de `TvWindowManager`.
- Confirmar qué otras apps llaman a `PrjScreen`.


## Diff real contra AOSP 11 (android-11.0.0_r45) — 2026-11-25

Método: `tools/analisis/aosp_diff.py` compara clases/miembros de framework.jar y services.jar (dex) con el código fuente de frameworks/base r45. Resultados crudos: `firmware/analisis_fw_aw/diff_framework.txt` (2038 clases sin fuente / 1204 miembros nuevos) y `diff_services.txt` (864 / 545). Mucho es ruido (protobuf, HIDL/AIDL de otros repos, backports posteriores al tag r45: el tag es de 2021-07, el parche del firmware de 2022-02). Lo siguiente es la parte realmente de Allwinner/Magcubic.

### framework.jar
- `android.os.PrjScreen` (acceso a hardware del proyector): get/set_auto_keystone, get/set_auto_focus, get/set_angle_offset, get_sensor_real_angle, get_motor_limit_status, set/get_fan_level, get_fan_run_status, set_fan_check_enable, get/set_bright, get/set_led_power, get_led/lcd/avd_temperature, get_temp_adc, get/set_hdmi_mode, battery_level/state. Constantes: FAN_LEVEL_PATH, MOTOR_UPDN_PATH, LED_GPIO_PATH, GET_DLP_RESOLUTION_PATH, PRJ_I2C_PATH_3438, PRJ_3D_ENABLE (→ acceso por sysfs/I2C, no por servicio).
- `android.os.PrjUtil`: get_devval / set_devval (lectura/escritura de ficheros de dispositivo).
- KeyEvent: 36 keycodes nuevos: KEYCODE_PRJ_{AUTO_FOCUS, FOCUS_UP, FOCUS_DN, KEYSTONE, CALIBRATION, MODE, RATIO, SOURCE, ZOOM_IN/OUT, BT_SPEAKER, BRC_PAIR, FACTORY_RESET, FACTORY_TEST, PIC_TEST, STRESS_TEST, HTC_DEF1..7}, KEYCODE_MOUSE, TV_SYSTEM, SUBTITLE, SCREENSHOT, APPS, AUDIO, BROWSER, EXPAND, FAVOURITE, GOTO, LOOP, MOVIE, ZOOM.
- Settings.System: AUDIO_OUTPUT_CHANNEL (+PRE/SAVE), BLUETOOTH_MODE_DEFINITION, ENABLE_PASS_THROUGH, TV_AFC_ENABLE, TV_BLUE_SCREEN_TIPS, TV_CHANNEL_LOCK_ENABLE, TV_MOUSEMODE_POINTERSPEED, TV_MOUSEMODE_STEPDISTANCE, TV_PARENTAL_CONTROLS_PIN, TV_SETTING_MENU_DISMISS_TIME, TV_SNOW_SCREEN_ENABLE.
- Settings.Global: TV_MANUAL_FOCUS, TV_SOURCE_SCALE, INPUT_LIVETV_SUPPORT, INPUT_RECOVERY, INPUT_SOUCE_RECENT_RECORD/RECOVERY_RECORD, HDMI_CONTROL_AUTO_INPUT_PASSTHROUGH, HDMI_CONTROL_AUTO_SET_LANGUAGE, PPPOE_ENABLED, RTC_CONTROL_ENABLED, POWER_BUTTON_SHORT_PRESS.
- Otros: `android.aw.*`, TvSignalInfo, TvSettingsEnums, IWindowManager con API de ratón, PowerManagerInternal (modos extra), Context con servicios KONKA/DONGLE/PPPOE, extensiones de MediaPlayer/TimedText (subtítulos).

### services.jar
- `PhoneWindowManager`: ~136 miembros nuevos. Foco/trapecio: interceptMotorCtrlUp/Dn, cancelPendingMotorCtrl*, mMotorCtrl*Runnable/Repeat, MOTOR_CTRL_PATH, getMotorValue, ManualFocusDialog, flag_manualfocus, recognizesKeystone, mKeystoneReceiver, mProjectiveModeKeystoneReceiver, efect_tp_correct, mudduToTpPx, DU_HP_V/DU_LR_V/TP_LCD_W/H (matemática de corrección), mGetcurangleDetectRunnable, ori_not_move_angle, pre_angle/curAnger. Fuentes: startComeHdmi/Hdmi2/Cvbs1, mHdmiAutoDetectRunnable, mCvbs1AutoDetectRunnable, startSpdif, changeToSink/changeToSource. Ventilador: htc_fan_flag, mGetcurfanstatusRunnable. Bluetooth: mBtspeakerReceiver, Def_open_bluetooth, bluetooth_mode. Cast: startAirplay, startEshare, startFeituWired/WirelessCast. Ratón/gestos: injectMotionEvent, sendSwipe, mfakeswipe*/mfakescroll*. Otros: USBA_SW_GPIO/usba_sw_path (conmutación USB-A), pantalla de pruebas de fábrica (enter_featurestest_flag, f6_count), apps de operadoras chinas (mStart*tvRunnable).
- `HdmiControlService`, `TvInputHal`, WMS/IMS (nativos del modo ratón), `PackageManagerService` (filterInstall), `SystemServer` (startAwbms), hooks `Aw*` en AMS/OomAdjuster, `ShutdownThread` (backlight/animación), `InputMethodManagerService`, y clases `com.softwinner.tv.*` embebidas.

### Conclusión
Los parches de Allwinner son extensos pero **localizados y aditivos**: casi todo son miembros/clases nuevas, no cambios de comportamiento de AOSP. Foco motorizado, trapecio, ventilador, LED y temperaturas pasan por `PrjScreen`/sysfs (+ `motor-control.ko`), y la lógica de teclas PRJ_* está en PhoneWindowManager. Esto es **portable por rebase** a Android 12 (reaplicar como parche sobre frameworks/base A12), con trabajo por hacer en PhoneWindowManager (136 miembros) y HdmiControlService, que son los puntos de mayor conflicto.

### Checklist de preservación por función
| Función | Dónde vive | Riesgo al portar |
|---|---|---|
| Foco motorizado | PrjScreen + MOTOR_UPDN_PATH + motor-control.ko + PWM interceptMotorCtrl* + ManualFocusDialog | medio (rebase PWM) |
| Auto-foco / trapecio auto | PrjScreen.get/set_auto_*, sensor ángulo (stk83xx), mKeystoneReceiver, mudduToTpPx | medio-alto |
| Entradas HDMI/CVBS/TV | HdmiControlService, TvInputHal, tvserver HAL, startComeHdmi* | alto (HAL tvserver exige target-level 5) |
| MEMC / PQ | vendor.aw.hardware.pqcontrol, libs vendor | bajo (vendor) |
| Audio / SPDIF / BT speaker | audio HAL 6.0, softwinner.audio.jar, startSpdif, mBtspeakerReceiver | medio |
| Mando IR modo ratón | multi_ir + KEYCODE_MOUSE + API ratón WMS/IMS + Settings TV_MOUSEMODE_* | medio-alto |
| Ventilador / LED / temperaturas | PrjScreen sysfs | bajo |
| Batería/DC | PrjScreen.battery_* | bajo |
| awbms / OOM | SystemServer.startAwbms, hooks AMS | medio |
| PPPOE / Konka / Dongle | Context services | bajo (prescindible) |
| Fábrica / test / operadoras chinas | PWM | prescindible |

### Siguientes pasos (solo lectura)
1. Lectura a fondo de PrjScreen/PrjUtil, TvWindowManager y PhoneWindowManager$udduToTpPx (¿sysfs o servicio? qué rutas exactas).
2. Localizar apps que llaman a PrjScreen (Settings, SystemUI, launcher) para saber qué UI hay que replicar en el launcher nuevo.
3. Opcional: diff de SystemUI y TvSettings.


## Lectura a fondo: PrjScreen, PhoneWindowManager y apps que los usan (2026-11-25)

### PrjScreen/PrjUtil: todo es sysfs + propiedades (no hay servicio)
`PrjUtil.get_devval/set_devval` leen/escriben ficheros sysfs; `PrjScreen` solo es una fachada.
| Función | Ruta / propiedad |
|---|---|
| Ventilador (nivel) | `/sys/devices/platform/2009800.fan/speedlevel` + `persist.sys.prj.fanlevel` |
| Ventilador (estado) | `.../2009800.fan/fan_status`; `fan_enable_check` en `/sys/devices/fan.30` |
| Temperaturas | `.../2009800.fan/{avdtemp,lcdtemp,ledtemp}_read`, `lcdadc_read` |
| Motor foco: límite | `/sys/devices/platform/motor_ctr/motor_limit` |
| Motor foco: orden | `/sys/devices/platform/motor_ctr/motor_ctrl` (escrita desde PhoneWindowManager) |
| LEDs | `/sys/devices/platform/soc@2900000/soc@2900000:leds@0/leds/{led4-backlight,led3-b,status-g,pwr-r}/brightness` |
| Ángulo (acelerómetro) | `.../2502400.twi/i2c-1/1-0018/input/input4/stk83xx/{cur_angle,cur_panelvalue}`; reset `stk83xx/sc7a20_reset` |
| Auto-foco / auto-trapecio | propiedades `persist.sys.vafocus`, `persist.sys.tpryxcrt` (solo flags; la lógica la ejecutan las apps) |
| HDMI mode | `persist.sys.prj.hdmimode` |
| Conmutador USB-A | `/sys/devices/platform/fan_ctrl/usba_sw` |
| HDMI hotplug | `/sys/class/switch/hdmi/state` |

Rutas **obsoletas** (restos de otro SoC/placa, probablemente inexistentes en H713): `prj343x/sensor_offset`, `prj343x/uevent`, `ff3d0000.i2c/i2c-4/4-001b/sensor_angle`. Verificar en vivo antes de depender de ellas.

### Trapecio (keystone)
- La app de Ajustes (`HotackSettingsT08_QZ`, actividad `com.htc.activity.KeystonecorrectionActivity`) envía el broadcast `android.intent.hotack_keystone`; `PhoneWindowManager$36` lo recibe y fija `persist.sys.keystoneAngle`/`tpryauto`.
- `PhoneWindowManager.recognizesKeystone()` lee las 8 propiedades de esquinas `persist.display.keystone_{ltx,lty,rtx,rty,lbx,lby,rbx,rby}` (+ `persist.sys.zoom.value`, `persist.sys.panelvalue`) y envía `android.htc.sensor_angle_up/down` (para el canal `hy300pro_c450`).
- Entradas de ángulo: acelerómetro stk83xx; `PhoneWindowManager$38` escucha el uevent y resetea el sensor.
- **Sin resolver**: quién aplica de verdad la deformación a partir de `persist.display.keystone_*`. No hay cadena `keystone` en libs del vendor ni en el módulo de pantalla de boot_a; los nombres deben componerse en tiempo de ejecución, o lo hace el HWC/driver de display. Pendiente: desensamblar `hwcomposer.ares.so` y el módulo de display (`disp`).

### Apps que usan estas APIs (a replicar o conservar)
- `HotackSettingsT08_QZ` (Ajustes del proyector: trapecio manual/auto, foco `com.hysd.vafocus.VajzActivity`, PQ vía `DisplayPQManager`).
- `DragonBox` (keystone, vafocus, motor_ctrl, PrjScreen), `CloseDialog_L010` (PrjScreen, motor_ctrl, vafocus), `HTCLauncherEN_QZ` (PrjScreen), `DragonAgingTV`, `StoreOS`, `HYK_TEST_T08`, `SystemUI` (keystone).
- Esto confirma que **la UI y lógica de foco/trapecio vive en apps de Magcubic**; el launcher nuevo puede ignorarla siempre que se conserven estas apps (o se reescriba el flujo) y `services.jar`/`framework.jar` parcheados.

### Implicaciones
1. Portar a A12 = rebase de `PrjScreen`, `PrjUtil`, keycodes PRJ_* y los ~136 miembros de PhoneWindowManager; el hardware se maneja por sysfs, así que **no depende del target-level del vendor**.
2. Para el stage 1 (A11 limpio) hay que **conservar**: HotackSettingsT08_QZ, DragonBox (o su parte de foco/keystone), CloseDialog_L010, y los broadcasts `android.intent.hotack_keystone`, `android.intent.projective_mode`, `com.htc.auto_keystone`.
3. Pendiente crítico: localizar el consumidor de `persist.display.keystone_*` (HWC/driver) antes de decidir si el trapecio sobrevive a un cambio de HWC/Android.


## Dónde se aplica realmente el trapecio (2026-11-25)

- **No** está en el HWC (`hwcomposer.ares.so` solo abre `/dev/ge2d`, `/dev/decd`, `sw_sync`; no lee ninguna propiedad `keystone`) ni en SurfaceFlinger/libs de system/product (ninguna cadena `keystone` fuera de services.jar y prop.default). Los `setMatrix` de services.jar son AOSP estándar.
- El H713 del HY300 lleva un **coprocesador MIPS** (display/PQ/MEMC) cargado por el driver integrado en el kernel `sunxi-mipsloader` (en boot_a/vendor_boot: `/dev/mipsloader`, `/sys/class/mips/mipsloader_panelparam`, memoria reservada `/Reserve0/mips`). El firmware `display.bin` lo carga `libmips.so` (`libmips_load_firmware`). `libmips.so`, `libtvpq.so` y `tvserver` (HAL `vendor.aw.homlet.tvsystem.tvserver@1.0`) escriben `mipsloader_panelparam` (`PanelControl::getBootPanelParam`, `GlobalData::initPanelParam`).
- El proyecto de referencia `shift/sun50iw12p1-research` llega a la misma conclusión: trapecio electrónico = interfaz sysfs `panelparam` del MIPS (driver `sunxi-mipsloader.c`).
- La app de Ajustes también escribe rutas **heredadas de Rockchip** (`/sys/devices/ff140000.i2c/i2c-2/2-001b/{manual_Keystone_mode,panel_keystone_enbale}`) que casi seguro no existen en el H713 (la app es genérica "Hotack/HTC" compartida entre placas). Verificar en vivo.
- Motores: el DTS de investigación define `hy300,keystone-motor` (stepper + final de carrera = `motor-control.ko`, `/sys/devices/platform/motor_ctr/*`).

### Conclusión para la ROM
El trapecio y el PQ **no dependen de Android**: dependen de (kernel con `sunxi-mipsloader` + `display.bin` + `libmips.so`/`libtvpq.so`/`tvserver` del vendor). Mientras el vendor y el kernel se conserven intactos, subir de versión de Android no los rompe; lo que cambia es la capa de framework (PWM/apps Hotack), que es un parche reaplicable. Esto refuerza que el HAL `tvserver` (HIDL 1.0, `target-level 5`) y el kernel 5.4 propietario son el verdadero ancla del vendor, no el framework.

### Pendiente
1. Confirmar en vivo (Android arrancado, ADB con serial y modelo verificados) qué rutas existen: `/sys/class/mips/mipsloader_panelparam`, `motor_ctr`, `2009800.fan`, y si las de `ff140000.i2c` NO existen.
2. Leer `libtvpq.so`/`libmips.so` para ver el formato de `panelparam` y cómo se traducen las esquinas `persist.sys.keystone.*` hasta allí (quién las envía: probablemente tvserver/PQ vía el servicio al recibir el broadcast).
3. Para la etapa 1 el Android debe arrancar de nuevo (boot_a ahora es el recovery v10): restaurar boot_a antes de pruebas en vivo.


### Resultado de leer libmips/libtvpq/tvserver (2026-11-25)
- `libmips.so` solo carga el firmware `display.bin` y analiza la config del panel (`PanelConfigParser`, `parsePanelSetting`, `parsePwmSetting`, `parsePrimaryGamut`, `getBootPanelParam`, `libmips_restart/powerdown`); **no** contiene lógica de trapecio.
- `libtvpq.so`/`tvserver`: PQ (brillo, contraste, matiz…), relación de aspecto, overscan (`PQOverScan::setWindow`), espejo LVDS, CEC, EDID; **sin** cadenas keystone/warp/trapezoid.
- `libPxScale.so` (Ajustes) solo calcula ratio de píxeles.
- Búsqueda en todo system/product/vendor: ninguna librería nativa consume `persist.display.keystone_*` / `persist.sys.keystone.*`.
- **Conclusión provisional**: el consumidor de las esquinas no es identificable estáticamente. Hipótesis: el MIPS lo hace con `display.bin` recibiendo datos por `panelparam`/ioctl desde un proceso no identificado, o las propiedades son restos (otra placa) y el trapecio real del HY300 Pro se hace con la ruta sysfs/kernel. **Solo se resolverá en vivo**: con Android arrancado, cambiar el trapecio en Ajustes y observar `getprop persist.*keystone*`, `/sys/class/mips/*`, `dmesg`, y `strace`/logcat de tvserver/system_server.


## Pruebas en vivo (2026-11-25, Android 11 en slot _a, SELinux permissive, shell sin root)
- Rutas existentes: `/sys/class/mips/{mipsloader_info,mipsloader_panelparam}` (status RUNNING; mips mem 0x4b100000–0x4d940fff; panelparam→`panel_config.ini`), `/sys/devices/platform/motor_ctr/{motor_ctrl,motor_ctrl_no_limit,motor_ctrl_time,motor_limit}`, `/sys/devices/platform/prj343x/{sensor_angle,sensor_offset,sensor_report,sensor_type,xyz_data}`, `/sys/devices/platform/fan_ctrl/{debug_fantrl,usba_sw}`, stk83xx en i2c-1/1-0018.
- NO existen: `2009800.fan/*` (PrjScreen fan/temperaturas obsoleto en este modelo), `ff140000.i2c/*` (Rockchip). config.ini del Hotack de este modelo: isFan=false, autoFocus=false, focusSettings=false, correctionSettings=false; sí autoKeystone/manualKeystone/initAngleCorrect/projectMode/screenZoom; sensorPath=prj343x/xyz_data.
- Prueba "Zoom de pantalla" (ScreenZoomActivity): cambia `persist.vendor.overscan.main` 87→84 (+`persist.vendor.save.overscan`), `persist.sys.zoom.value` y los 8 `persist.display.keystone_*` (todos 133/134 = cuatro esquinas x,y). `tvserver` usa `PQOverScan::setWindow` y `/data/vendor/tvconfig/pq_overscan_config.ini` (HAL SX6, `THal_Vp_Wce_*` = ventana de captura/espejo). `persist.display.keystone_*` es por tanto la **representación de las 4 esquinas** que usa también el zoom; el consumidor es tvserver vía overscan, no HWC.
- Modo proyección (espejo): `THal_Vp_Wce_SetMirrorMode` en tvserver.
- Pendiente: probar el trapecio manual real (KeystonecorrectionActivity) y el auto, para ver si usan `persist.sys.keystone.*`, `panelvalue` y qué responde (tvserver/mips).
- Archivos: `logs/props_antes_keystone_20261125.txt`, `logs/props_despues_keystone_20261125.txt`.


### Prueba en vivo del trapecio automático (rueda de inclinación), 2026-11-25 15:00
- Al girar la rueda manualmente: `prj343x/sensor_angle` = -45, `xyz_data` = -838,-65,-517 (acelerómetro). En Ajustes no hay opción visible de trapecio manual; el modo activo es el **automático**, `com.htc.activity.CorrectionActivity` (UI de corrección).
- Cadena observada: sensor → `PhoneWindowManager` (`mGetcurangleDetectRunnable`/`recognizesKeystone`) fija `persist.sys.keystoneAngle=-45` → la app envía `android.intent.hotack_keystone` (7 veces; `WindowManager: zy add keystone receiver!`) → cambian `persist.display.keystone_ltx` 133→41, `persist.vendor.save.tpryauto`=1 y `sys.temp_pass`=1.
- No hubo trazas de `tvserver` en esa ventana: el consumidor final de las esquinas sigue sin verse en logcat (puede ser el MIPS directamente por driver, o tvserver sin log). Pendiente: `strace`/root o ftrace; con shell sin root no se ve.
- Identidad de arranque: Android arranca desde slot _a, `root=/dev/mmcblk0p5` en cmdline (boot_a), fingerprint `ADT-3/adt3/adt3:11/RP1A.201005.006/eng.projector.20240716.173712:user/release-keys`. Falta verificar si `boot_a` actual es stock o el recovery v10 con ramdisk Android (el usuario no restauró nada).
- dmesg legible por shell: muestra `mipsloader: mips start` repetido (arranque del MIPS) a los 4.4 s.

## Corrección: el trapecio lo aplica SurfaceFlinger (2026-11-26)

Las conclusiones del 2026-11-25 ("el trapecio no depende de Android", "ninguna cadena keystone en SurfaceFlinger") eran **erróneas**.

- Comprobado en `firmware/etapa8/system_a.img` (extraído con `debugfs`): `/system/lib/libsurfaceflinger.so` tiene `NEEDED libkeystone.so`, importa `getKeyStoneMatrix`, `rgba2yuv` y `draw_edge`, y contiene `persist.display.keystone_{ltx,lty,rtx,rty,lbx,lby,rbx,rby}`, `persist.sys.keystone_vaf*` y `keystoneRendering`.
- `/system/lib/libkeystone.so` (18 KB) exporta `createKeystoneShader`, `render_frame`, `saveKeystonePara`, `uploadPosition` y lee `persist.display.keystone.alias.{enable,scale,edge}`.
- Consecuencia: la deformación se hace en la **GPU, dentro de SurfaceFlinger**. Android 12 de AOSP no la tiene: **ni trapecio ni zoom por esquinas funcionarán hasta portar ese parche** a SurfaceFlinger/RenderEngine de A12.
- Pendiente: desensamblar `libkeystone.so` y las llamadas desde SurfaceFlinger; localizar quién lee `persist.vendor.overscan.main`.

### Algoritmo de `libkeystone.so` (desensamblado 2026-11-26, `getKeyStoneMatrix`)
- Entrada: 8 flotantes, desplazamiento normalizado de cada esquina hacia dentro. Vértices en coordenadas de recorte: arriba-izq `(-1+2a0, 1-2a1)`, abajo-izq `(-1+2a2, -1+2a3)`, abajo-der `(1-2a4, -1+2a5)`, arriba-der `(1-2a6, 1-2a7)`.
- Valida que cada coordenada quede en [-1, 1]; calcula la homografía cuadrado-a-cuadrilátero y devuelve una matriz 4x4.
- Dibujo: la imagen compuesta se pasa por `rgba2yuv` (BT.709), se dibuja como parche teselado 64x64 (`render_frame`) y `draw_edge` suaviza los bordes.
- Pendiente: desensamblar en SurfaceFlinger la conversión de `persist.display.keystone_*` a esos 8 flotantes. Para A12 la opción más limpia es una implementación propia en RenderEngine (SkiaGL), sin reutilizar el binario.
