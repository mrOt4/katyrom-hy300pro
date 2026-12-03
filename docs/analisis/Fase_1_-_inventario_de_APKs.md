---
tags: [hy300, fase1, apks, debloat]
fecha: 2026-11-24
---
# Inventario de APKs del firmware actual (85 APKs)

Continua [[Fase 1 - super y apps]]. Parte de [[HY300Pro]].
Generado con `scripts/apk_inventory.sh` (debugfs rdump + `aapt dump badging`). Datos: `logs/apk_inventario_actual.csv`; APKs en `firmware/actual_apks/` (644 MB).
Limite: las columnas `sharedUserId` y `persistent` del CSV salieron vacias/0 para todos; **no son fiables** (parseo de aapt a revisar).

## Paquetes de interes (carpeta -> paquete, version)
**Capa del fabricante (prefijo `com.htc.*` / `com.hotack.*`)**
- `EventUploadService-V1` -> `com.htc.eventuploadservice` 2412161601. Pocos permisos (6), arranque al boot. magcubic-root lo senala como sensible a la privacidad (sin verificar).
- `ExpandSDK-V1` -> `com.htc.expandsdk` 2501101405 (ene 2025). SYSTEM_ALERT_WINDOW + boot. **No existe `com.hotack.silentsdk`** (el que cita magcubic-root) en esta build; el nombre aqui es distinto, hay que mirar su codigo.
- `StoreOS` -> `com.htc.storeos` 2412181023: INSTALL/DELETE_PACKAGES, WRITE_SECURE_SETTINGS.
- `HtcOtaUpdate_QZ-V1` -> `com.htc.htcotaupdate` 2411291645; `UpdateService_L010` -> `android.rockchip.update.service` (nombre Rockchip en un H713); `Update` -> `com.softwinner.update`.
- `HTCLauncherEN_QZ` -> `com.htc.htclauncherhighenglishd08` 1.4.5 (launcher).
- `HotackSettingsT08_QZ` -> `com.htc.htcsettings` 1.6.8: 33 permisos, WRITE_SECURE_SETTINGS, RECORD_AUDIO. **Probablemente ajustes de keystone/enfoque: no tocar.**
- `SN_and_MAC` -> `com.hotack.writesn` 1.0.3 (escritura de numero de serie/MAC).
- `CloseDialog_L010` -> `com.htc.closedialog` (SYSTEM_ALERT_WINDOW, REBOOT).
- `HYK_TEST_T08-V2` -> `com.htc.hyk_test` 2.2.5 (pruebas de fabrica; REBOOT, ubicacion, microfono).
- `HtcOfficeSuite` -> `com.mobisystems.office` 13.9.47268.

**Allwinner / pruebas de fabrica**
- `DragonAgingTV` `com.softwinner.agingdragonbox`, `DragonBox` `com.softwinner.dragonbox`, `DragonAtt` `com.softwinner.dragonatt`: herramientas de envejecimiento/test, muchos permisos.
- `AwLiveTv`, `AwSource`, `AwManager`, `AwTvProvision`, `AwTvVolume`, `AwlogSettings`, `MiracastReceiver`, `TvdVideo`, `TvdFileManager`, `VideoInputService` (`com.softwinner.vis`), `ImageParser`, `SettingsAssist`: plataforma TV/video de Allwinner; **pueden ser necesarias para entrada de video, volumen o decodificacion**.

**Google**
- `PrebuiltGmsCore` (`com.google.android.gms` 21.48.57, 257 permisos), `PlayStoreTv` (`com.android.vending` 36.2.11), `GoogleServicesFramework`. Quitarlos o no depende del objetivo (ROM con o sin GApps).

## Siguiente
1. Analisis estatico de `EventUploadService-V1` y `ExpandSDK-V1` (cadenas, URLs, receivers) antes de decidir su eliminacion.
2. Repetir el inventario sobre el `super.fex` del T08 y comparar.
3. Confirmar con Tenkai OS que se puede quitar.
