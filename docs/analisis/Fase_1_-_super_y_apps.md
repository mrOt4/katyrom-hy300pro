---
tags: [hy300, fase1, super, apps, debloat]
fecha: 2026-11-24
---
# Fase 1: contenido de `super` y lista de apps (firmware actual)

Continua [[Fase 1 - extraccion y comparacion con T08]]. Parte de [[HY300Pro]].

## `super` (lpdump / lpunpack, en `firmware/actual_extraido/super_parts/`)
- Metadatos LP 10.2, 3 slots, flag `virtual_ab_device`.
- Particiones logicas del slot A (grupo `sb_a`, "readonly,updated"): `system_a`, `vendor_a`, `product_a`. Las tres son **ext4**.
- Hay ademas `system_a-cow`, `vendor_a-cow`, `product_a-cow` (grupo `cow`, magic `SnAP`): restos de un snapshot Virtual A/B de una OTA. Pendiente de entender su relacion con lo que se ejecuta realmente.
- `system_a` confirma el build actual: `UI_Veng.projector.20250117.194417`, fecha 17 ene 2025.
- Dato a aclarar: `ro.system.build.fingerprint` de system_a dice Android 10 (`QTT1.200116.002.B6`), mientras el fingerprint global del aparato es Android 11 (`RP1A.201005.006`).
- No hay `sudo`, asi que no se monta; se lee con `debugfs` (solo lectura) y `7z`.

## Apps en `/system/app`
AwLiveTv, AwlogSettings, AwSource, BasicDreams, Bluetooth, BluetoothMidiService, CertInstaller, CompanionDeviceManager, CtsShimPrebuilt, DragonAgingTV, DragonAtt, DragonBox, EasterEgg, **EventUploadService-V1**, ExactCalculator, ExtShared, HTCLauncherEN_QZ, HtcOtaUpdate_QZ-V1, HTMLViewer, ImageParser, KeyChain, LatinIME_Hdi_Bzi, MiracastReceiver, NfcNci, NFXAccessibility, PacProcessor, PlatformCaptivePortalLogin, PrintRecommendationService, PrintSpooler, RKMusic, SecureElement, **StoreOS**, TvdVideo, Update, WallpaperBackup, WebScreensaver.

## `/system/priv-app`
AwManager, AwTvProvision, AwTvVolume, BackupRestoreConfirmation, BlockedNumberProvider, BuiltInPrintService, CellBroadcastServiceModulePlatform, CtsShimPrivPrebuilt, DownloadProvider, DownloadProviderUi, DynamicSystemInstallationService, ExternalStorageProvider, FusedLocation, GoogleServicesFramework, InProcessNetworkStack, InputDevices, LocalTransport, ManagedProvisioning, MediaProviderLegacy, MtpService, MusicFX, PackageInstaller, PlatformNetworkPermissionConfig, PlayStoreTv, PrebuiltGmsCore, ProxyHandler, SettingsAssist, SettingsProvider, SharedStorageBackup, Shell, SoundPicker, StatementService, TvdFileManager, TvProvider, UserDictionaryProvider, VideoInputService, VpnDialogs.

## `/product`
- app: CloseDialog_L010, **ExpandSDK-V1**, HotackSettingsT08_QZ, HtcOfficeSuite, HYK_TEST_T08-V2, ModuleMetadata, PackageOverride, SN_and_MAC, UpdateService_L010, webview.
- priv-app: OneTimeInitializer, SettingsIntelligence.
- overlay: AwAccentColor, AwIconShape, framework-res RRO, GoogleSearchGoOverlay, NetworkStackConfig, TetheringConfig.

## Candidatos a revisar (NO eliminar sin analizar)
Nombres de carpeta, no nombres de paquete: hay que mirar el AndroidManifest/permisos de cada APK.
- Telemetria / terceros: `EventUploadService-V1`, `ExpandSDK-V1` (magcubic-root senala `com.htc.eventuploadservice` y `com.hotack.silentsdk`; afirmacion sin verificar por mi).
- Actualizaciones OTA propias: `HtcOtaUpdate_QZ-V1`, `Update`, `UpdateService_L010`.
- Tienda / launcher: `StoreOS`, `HTCLauncherEN_QZ`.
- Pruebas de fabrica: `DragonAgingTV`, `DragonAtt`, `DragonBox`, `HYK_TEST_T08-V2`.
- Probablemente necesarias para el hardware (keystone, enfoque, MEMC, TV): `AwManager`, `AwTvProvision`, `AwSource`, `HotackSettingsT08_QZ`, `SN_and_MAC`, `AwlogSettings`. No tocar hasta confirmar.

## Siguiente
- Obtener nombres de paquete y permisos con `aapt`/`apktool` de cada candidato.
- Comparar con la lista del T08 (`firmware/extraido/super.fex`, hay que `simg2img` + `lpunpack`) y con Tenkai OS.
- Revisar el ramdisk de `boot_a`/`vendor_boot_a`.
