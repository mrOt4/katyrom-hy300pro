# Análisis: OTA, tienda, launcher, ramdisks e inventario extra (2026-11-24)

Continuación de [[Fase 1 - inventario de APKs]] y [[Dependencias entre apps y hallazgos de sistema]]. Todo estático, sobre ficheros extraídos del backup; no se tocó el proyector.

## 1. Inventario completo (tarea 3)
- `/system_ext` vive en `system_a:/system/system_ext` (no hay partición lógica aparte). Solo `priv-app` con 7 APKs: CellBroadcastAppPlatform, Screenshot (`com.softwinner.screenshot`), SettingsSetup (`com.softwinner.settingssetup`), StorageManager, SystemUI, TvSettings, WallpaperCropper. Casi todo AOSP.
- `/vendor/app` y `/vendor/priv-app`: vacíos. `/vendor/overlay`: solo `framework-res__auto_generated_rro_vendor.apk`. `/odm` (symlink en system, real en `vendor_a:/odm`): solo `etc` (build.prop). Sin APKs.
- `vendor_a:/zeasn/whiteList.conf`: lista de paquetes (`com.htc.storeos`, `com.htc.htcsettings`, Netflix, Aptoide, eshare, etc.). Resto del ecosistema Zeasn; no se ha determinado quién la lee.
- Total de APKs con apps de usuario del sistema: 85 + 7 = 92. CSV: `logs/apk_inventario_system_ext.csv`.

## 2. lmkd_whitelist y awbms_config
- Ambos son listas de paquetes exentos del gestor de memoria/background (AWBMS de Allwinner). Incluyen muchos paquetes que NO están instalados (emuladores androidemu/vrt, IPTV chinos, eshare, mphotool…): son restos de otros productos, no indican apps presentes.
- Relevantes para nosotros: `com.htc.eventuploadservice`, `com.htc.expandsdk`, `com.htc.mqttclient`, `com.htc.storeos`, `com.htc.htcotaupdate`, `android.rockchip.update.service`, `com.htc.closedialog`, `com.htc.screensaver`, `com.htc.clearmemory`. Quitar un paquete de la lista no rompe nada; dejarlo tampoco.
- `awbms_config`: `limit: 12`, `memoryLimit: 450,0`, `lmk: false`. Prefijo `com.softwinner` y `com.android` siempre exentos.

## 3. Ramdisks
- `boot_a` (cabecera v3, kernel 21,9 MB, ramdisk LZ4 13,7 MB): es un **ramdisk de recovery** (no hay partición `recovery`): `system/bin/recovery`, `adbd --root_seclabel=u:r:su:s0 --device_banner=recovery`, `fastbootd`, `charger`, `sepolicy`, `first_stage_ramdisk`. `init.rc` solo define ueventd, charger, recovery, adbd, fastbootd.
- `vendor_boot_a` (v3, ramdisk 48 KB): `first_stage_ramdisk/fstab.sun50iw12p1` (system/vendor/product lógicos ext4 ro, `slotselect`; userdata **f2fs** con `checkpoint=fs`; `media_data`→/oem vfat; metadata ext4), módulos `sunxi_addr`, `sunxi-ve`, `sunxi_tvtop`, `backlight`, `google-ve` y `init.recovery.sun50iw12p1.rc` (idéntico al de boot: insmod `gslX680new.ko`, `ge2d_dev.ko`, `vs_io_helper.ko`; servicio `multi_ir`).
- **Cmdline de vendor_boot:** `androidboot.selinux=permissive`, `buildvariant=user`, dynamic_partitions retrofit. Dato a verificar en el dispositivo (`getenforce`): si de verdad corre permisivo, la seguridad de SELinux está desactivada y es relevante para el modelo de amenazas.
- Implicación para el flasheo: al no haber `recovery`, el modo recovery/fastbootd se arranca desde `boot`; cualquier boot parcheado (Magisk) debe conservar ese comportamiento.

## 4. Apps de actualización, tienda y launcher (tarea 2)

| App | Paquete | Qué hace | Red / telemetría | Decisión |
|---|---|---|---|---|
| StoreOS | com.htc.storeos (v2412181023, target 34) | Tienda propia "App Store". Servicios Download/CheckUpdate/StartApp/PublicRequest, BootReceiver. Permisos: INSTALL (REQUEST_INSTALL_PACKAGES), DELETE_PACKAGES, CLEAR_APP_USER_DATA, MOVE_PACKAGE, WRITE_SECURE_SETTINGS, WRITE_DEVICE_CONFIG | `store-api.aodintech.com` (HTTP plano): `/app/install/report` (informe de instalaciones), `/sign/app/list`, `/sign/app/update/check`; `api.ipdatacloud.com` (geolocalización por IP, con clave API embebida) | **Candidata a eliminar.** Antes: `services.jar` y el launcher la referencian (`storeos.MainActivity`), hay que verificar que no se rompe; el launcher también llama a `/sign/app/list` |
| HtcOtaUpdate_QZ-V1 | com.htc.htcotaupdate | OTA online "Online upgrade". Permiso `RECOVERY`, boot receiver, servicios Download/UpgradeRemind/ReBoot | HTTP plano a `ota.triplesai.com:8080`, `otaapi.triplesai.com:8080` y la IP **139.199.190.220:8080** | **Eliminar** (con ROM propia un OTA del fabricante es inútil y, además, peligroso: puede imponer un firmware que sobrescriba el nuestro). Está en `hideApp.ini` y en las whitelists |
| UpdateService_L010 | android.rockchip.update.service | Servicio de actualización heredado de Rockchip (nombre RKUpdate*), receivers de BOOT/MEDIA_MOUNTED, permisos REBOOT/RECOVERY/MANAGE_EXTERNAL_STORAGE | Sin URLs en el dex | **Eliminar con HtcOtaUpdate** (dispara actualización al montar USB; es la ruta de actualización local por USB; ojo: perdemos esa vía, pero la de `auto_update.txt` es del bootloader, no de esta app) |
| Update | com.softwinner.update ("Local Update") | Actualizador local Allwinner (OtaService, AbUpdate/AbSelectPackage = A/B) | `api.bigbigcloud.cn/dh/v2/rest` | **No eliminar aún**: `services.jar` referencia `softwinner.update.ui.AbUpdate`; es la UI de update A/B. Deshabilitar red como mínimo |
| HTCLauncherEN_QZ | com.htc.htclauncherhighenglishd08 (v1.4.5) | **Launcher HOME por defecto**. Además gestiona batería (BatteryService, LowBattery, acciones `action.projector.dcin/batterylevel/battery_shutdown`), USB, señal (SignalActivity), guía | **SDK de estadísticas Baidu Mobstat** (352 apariciones; `hmma.baidu.com`, `dxp.baidu.com` autoTracker/circleConfig) + `store-api.aodintech.com/sign/app/list` + `forum.alliwava.com` | **No quitar sin sustituto.** Dos opciones: (a) conservarlo y neutralizar Baidu (bloqueo DNS/hosts, o parchear el APK, rompe la firma → hay que firmarlo con la clave de plataforma o dejar de ser priv), (b) sustituirlo por un launcher propio y reimplementar batería/DC-in/señal. Decidir tras ver si `HomeActivity` funciona sin red |

### Observaciones de seguridad
- Todo el tráfico de OTA/tienda va por **HTTP sin TLS** a dominios chinos y a una IP suelta, desde apps con permisos de sistema (RECOVERY, INSTALL/DELETE_PACKAGES). Un atacante en la red podría suplantar la respuesta. Más motivo para eliminarlas.
- Clave de API de `ipdatacloud` embebida en StoreOS (no usarla ni propagarla).
- Estos datos salen de cadenas del dex; no se ha comprobado el tráfico real. Pendiente (opcional, sin root): capturar tráfico desde el router o `dumpsys` en vivo.

## 5. Pendiente
- Verificar que `services.jar` tolera la ausencia de StoreOS/HtcOtaUpdate/UpdateService (no está probado).
- Decidir el destino del launcher (opciones a/b).
- Comprobar `getenforce` en el proyector (requiere confirmación, ADB con serial).
- `qw` (daemon su root) sigue sin probarse.
- Comparar con el inventario T08.
