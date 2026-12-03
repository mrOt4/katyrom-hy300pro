---
tags: [hy300, fase1, analisis-estatico, debloat, telemetria, anuncios]
fecha: 2026-11-24
---
# Analisis estatico: `EventUploadService-V1` y `ExpandSDK-V1`

Continua [[Fase 1 - inventario de APKs]]. Parte de [[HY300Pro]].
Metodo: APKs descomprimidos en el scratchpad, `aapt dump xmltree/permissions` y `strings` sobre `classes.dex`. **No se ejecuto nada ni se contacto ningun servidor.** Las conclusiones salen de cadenas y del manifiesto; no he descompilado el flujo de datos.
Ambos tienen el mismo patron (recursos ofuscados tipo AndResGuard, `DebugProbesKt.bin`, permiso `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`): parecen del mismo desarrollador.

## `com.htc.eventuploadservice` (system/app, v2412161601)
- Permisos: INTERNET, ACCESS_NETWORK_STATE, lectura/escritura de almacenamiento, RECEIVE_BOOT_COMPLETED.
- Componentes: `BootReceiver` (BOOT_COMPLETED, exportado), `EventService` (no exportado), `MainActivity` (exportada).
- Destino hallado en el codigo: **`http://event-api.aodintech.com/report`** (HTTP en claro, sin TLS).
- Cadenas que indican que se reporta: `deviceId`, `model`, `brand`, `IP_ADDRESS`, `wifi`, `region`, `language`, `location`, `app_name`/`package_name`, `usage`, `duration`, `screen`, `brightness`, `channel`, `source`, `token`, `sign`, versiones. Tambien `ALL_EVENT_REPORT`, `EXTRA_USAGE_TIME_REPORT_PACKAGES`, `getSystemProperties`, `TelephonyManager`, `com/htc/eventlib/bean/UploadResult`.
- Lectura probable: **telemetria de uso** (que apps y cuanto tiempo, identificador del aparato, IP, red). Dicho como hipotesis: son cadenas, no he confirmado el contenido real de cada peticion.

## `com.htc.expandsdk` (product/app, v2501101405)
- Permisos: INTERNET, **SYSTEM_ALERT_WINDOW**, FOREGROUND_SERVICE, KILL_BACKGROUND_PROCESSES, RECEIVE_BOOT_COMPLETED.
- Componentes: `ExpandSdkService` (**exportado**), `BootReceiver` (exportado), `MainActivity`, y el provider `com.tcl.ff.component.vastad.SetupProvider`.
- Metadatos: `tcl_app_key`, `partner_name`.
- Contiene una libreria completa de **anuncios VAST de TCL** (`com.tcl.ff.component.vastad.*`: VAST, InLine, Linear, Creative, Tracking, MediaFile).
- Servidores en el codigo: `http://pb-api.aodintech.com/api/collections/addialog/records?filter=` (coleccion "addialog": dialogos publicitarios), `euads-o.api.leiniao.com` (servidor de anuncios), y un enlace a `com.tcl.movieark` en Play Store.
- Lectura probable: **SDK de publicidad que muestra anuncios/dialogos superpuestos** al arrancar o durante el uso, descargados de la nube del fabricante.

## Conclusiones y cautelas
- Ninguno parece necesario para keystone, enfoque, video, WiFi o Bluetooth: no piden permisos de hardware ni son de la plataforma Allwinner.
- Son candidatos claros a eliminar, pero **antes hay que comprobar dependencias**: que ningun otro paquete (launcher `HTCLauncherEN_QZ`, `HtcOtaUpdate_QZ-V1`, `StoreOS`, `HotackSettingsT08_QZ`) enlace con sus servicios, y que el sistema no los espere al arrancar.
- `ExpandSdkService` exportado y receivers exportados: superficie de ataque innecesaria.
- magcubic-root cita `com.hotack.silentsdk`: **no existe en esta build**; el equivalente aqui seria `com.htc.expandsdk`.

## Pendiente
1. Buscar referencias a `com.htc.expandsdk` y `com.htc.eventuploadservice` en el resto de APKs, `framework`, `services.jar` y `init.rc`.
2. Repetir el analisis para `StoreOS`, `HtcOtaUpdate_QZ-V1`, `UpdateService_L010`, `Update` y `HTCLauncherEN_QZ`.
3. Verificar en el proyector vivo (cuando toque) si hay trafico hacia `aodintech.com` / `leiniao.com`, solo observando.
