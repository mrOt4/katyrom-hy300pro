# Etapa 1 - Android 11 limpio (debloat) + launcher nuevo

Estado: PROPUESTA (2026-11-25), pendiente de aprobación. Nada modificado. Trabajo siempre sobre copias de `system_a/vendor_a/product_a.img`.
Destino final sigue siendo Android 12; esta etapa es la base verificada.

## Reglas
- No se toca vendor, kernel, módulos ni HALs (trapecio, MEMC/PQ, motor, MIPS, tvserver dependen de ellos).
- Cada eliminación se valida con `pm`/logcat tras flashear; rollback = imágenes stock + FEL/recovery v10.
- Eliminar = quitar el APK (y su carpeta de oat) de la copia de la imagen, no editar bytes.

## Conservar (funciones del proyector y base del sistema)
| APK | Motivo |
|---|---|
| SystemUI, TvSettings, SettingsProvider, SettingsIntelligence(?), SettingsSetup | UI base y ajustes |
| HotackSettingsT08_QZ (`com.htc.htcsettings`) | trapecio automático, proyección, zoom |
| DragonBox, CloseDialog_L010, ExpandSDK-V1 | servicios/diálogos propios de Allwinner/Hotack (ExpandSDK a verificar) |
| AwTvVolume, AwManager, AwTvProvision | audio/volumen y gestión Allwinner |
| VideoInputService, AwSource, AwLiveTv, TvProvider | entrada de señal HDMI/AV |
| Bluetooth, BluetoothMidiService | BT (mando/altavoz) |
| PackageInstaller, DownloadProvider(+Ui), MediaProviderLegacy, ExternalStorageProvider, MtpService, StorageManager | instalación, USB, almacenamiento |
| InProcessNetworkStack, PlatformCaptivePortalLogin, PlatformNetworkPermissionConfig, ProxyHandler, PacProcessor | red/WiFi |
| InputDevices, KeyChain, CertInstaller, Shell, VpnDialogs, FusedLocation, ExtShared, CtsShim*, ModuleMetadata, PackageOverride, StatementService, SoundPicker, UserDictionaryProvider, BlockedNumberProvider, CompanionDeviceManager, SecureElement(?), WallpaperCropper, Screenshot | piezas de plataforma (riesgo de bootloop al quitarlas) |
| webview | WebView del sistema |
| TvdVideo, TvdFileManager, ImageParser | reproductor/archivos con decodificación por hardware (valorar) |
| LatinIME_Hdi_Bzi | teclado (mantener uno) |
| SN_and_MAC | números de serie/MAC |
| HTCLauncherEN_QZ | launcher actual; se mantiene hasta que el nuevo esté probado |

## Candidatos a eliminar (fase A, bajo riesgo)
HtcOfficeSuite (92 MB), HYK_TEST_T08-V2 (43 MB, test de fábrica), DragonAtt y DragonAgingTV (test/aging), EventUploadService-V1 (telemetría), EasterEgg, RKMusic, MiracastReceiver (evaluar si se usa para cast), StoreOS, ExactCalculator, AwlogSettings, PrintSpooler, BuiltInPrintService, PrintRecommendationService, BasicDreams, WebScreensaver, HTMLViewer, NfcNci, CellBroadcastAppPlatform y CellBroadcastServiceModulePlatform, ManagedProvisioning, DynamicSystemInstallationService, WallpaperBackup, SharedStorageBackup, LocalTransport, BackupRestoreConfirmation, MusicFX, NFXAccessibility, OneTimeInitializer.
Ahorro estimado: más de 250 MB.

## A decidir con el usuario (fase B)
- PrebuiltGmsCore (106 MB), GoogleServicesFramework, PlayStoreTv (56 MB): quitarlos libera mucho pero se pierde Play Store/Google; alternativa: instalar tienda propia.
- OTA: HtcOtaUpdate_QZ-V1, Update, UpdateService_L010: quitar para que no machaquen la ROM; antes comprobar que nada del sistema las exige.
- MiracastReceiver si se quiere conservar el cast.

## Launcher nuevo
Base `launcher de Gathin23/cleanyourtv`. A reimplementar: batería/DC, señal/entrada, accesos a ajustes del proyector (trapecio, zoom, modo de proyección). Instalar como app de sistema y retirar HTCLauncherEN_QZ solo tras probarlo.

## Pasos
1. Comprobar dependencias de cada candidato (`pm` paquetes que lo referencian, permisos, `sharedUserId`) en los APK extraídos.
2. Montar copias de system/product, retirar candidatos fase A, regenerar super.
3. Probar en el proyector (con confirmación previa de flasheo) y verificar: trapecio auto, zoom, HDMI, audio, mando IR, WiFi, BT.
4. Fase B y launcher.


## Decisiones del usuario (2026-11-25) y comprobación de dependencias
Decisiones: se MANTIENE Google Play (PrebuiltGmsCore, GoogleServicesFramework, PlayStoreTv) para poder actualizar apps; se MANTIENE el cast (MiracastReceiver); todo debe quedar actualizado.

Referencias encontradas (estático, strings de dex + configs):
- Solo en listas (lmkd_whitelist, awbms_config, hideApp.ini, DragonBox): sin dependencia dura; eliminar es inocuo.
- RKMusic (`com.android.music`): referenciado por TvdVideo, TvdFileManager y preferred-apps/custom.xml (AudioPreview) → CONSERVAR (sale de la fase A).
- HTMLViewer: referenciado por TvdFileManager y TvSettings → CONSERVAR (0 MB).
- PrintSpooler: referenciado por SystemUI y TvSettings → CONSERVAR el spooler, quitar solo BuiltInPrintService y PrintRecommendationService.
- HtcOfficeSuite (`com.mobisystems.office`): lo usa TvdFileManager para abrir documentos y está en hideApp.ini → decidir; por defecto CONSERVAR (se puede actualizar por Play).
- OTA (HtcOtaUpdate_QZ-V1, Update, UpdateService_L010): HotackSettingsT08_QZ tiene entradas que los llaman → fase B: neutralizar en lugar de borrar (comprobar que el menú no rompe).
- HYK_TEST_T08-V2: referenciado por CloseDialog_L010, HotackSettings y DragonBox → comprobar antes de quitar (probable lanzador de menú de fábrica).
- StoreOS (`com.htc.storeos`): referenciado por ExpandSDK-V1 y HTCLauncher → conservar hasta el launcher nuevo.
- LocalTransport: declarado en framework-sysconfig como transporte de backup → conservar (0 MB).
- sharedUserId `android.uid.system` en HYK_TEST, DragonAgingTV, EventUpload, RKMusic, StoreOS, Update*, Miracast, DynSystem: no afecta a quitar uno, pero no mezclar firmas.

Fase A revisada (eliminar): DragonAtt, DragonAgingTV, EventUploadService-V1, EasterEgg, ExactCalculator, AwlogSettings, BuiltInPrintService, PrintRecommendationService, BasicDreams, WebScreensaver, NfcNci, CellBroadcastAppPlatform, CellBroadcastServiceModulePlatform, ManagedProvisioning, DynamicSystemInstallationService, WallpaperBackup, SharedStorageBackup, BackupRestoreConfirmation, MusicFX, NFXAccessibility, OneTimeInitializer.


## Ejecución fase A (2026-11-25)
- Script `tools/restore_build_scripts/etapa1_debloat.py` (debugfs sobre copias, sin montar ni root). Log: `logs/etapa1_debloat_20261125.log`.
- Salida: `firmware/etapa1/system_a.img` y `firmware/etapa1/product_a.img` (mismo tamaño que los originales; originales intactos, e2fsck OK en los 4).
- Eliminados 21 paquetes (20 en system incl. CellBroadcastAppPlatform de system_ext, 1 en product). 127 ficheros y unos 18 000 bloques de 4 KiB (~70 MB) liberados dentro del ext4; las imágenes no se reducen.
- Pendiente: reconstruir super (lpmake con las particiones dinámicas retrofit), comprobar vbmeta/verity y flashear con confirmación; luego verificación funcional (trapecio, zoom, HDMI, audio, IR, WiFi, BT, Play, cast).


## Super y verificación de arranque (2026-11-25)
- `lpdump super.img`: system_a, vendor_a y product_a ocupan extents fijos; las imágenes de etapa1 tienen el mismo tamaño, así que NO hace falta `lpmake`: se parchean los bloques cambiados dentro de super.
- Verificado: system_a/product_a originales == extents de super.img. Cambian solo 105 bloques de 4 KiB (0,4 MiB): 96 en system, 9 en product (borrado en ext4 = solo metadatos). Datos en `firmware/etapa1/parche_super.{bin,json}`; scripts `etapa1_parche_super.py` (calcula) y `etapa1_aplicar_super.py` (aplica/`restore`, exige bloques originales antes de escribir). Logs `logs/etapa1_parche_super_20261125.log`.
- Verity/AVB: vbmeta_a flags 0 con hashtree de system/product (vbmeta_system), PERO el fstab de vendor no lleva `avb` en system/vendor/product (`wait,first_stage_mount,logical,slotselect`), por lo que Android no verifica dm-verity; y boot_a ya difiere del hash de vbmeta (recovery v10) y arranca igual. Conclusión: no se toca vbmeta (a confirmar al probar).
- Super en eMMC: LBA 599040. Aplicación por FEL/UMS (una escritura mínima). Rollback: `etapa1_aplicar_super.py restore` o `write_v6_boot_a_test.py`-style restauración desde backup.


## Resultado del flasheo de la fase A (2026-11-25)
- Parche aplicado por FEL/UMS (105 bloques verificados, `logs/etapa1_aplicar_super_20261125.log`). Arranca Android normalmente (boot_completed=1, fingerprint stock), sin crashes en el buffer crash. Confirma que no hace falta tocar vbmeta/verity.
- `pm list packages`: 87 paquetes. Eliminados ausentes salvo `com.android.nfx`, que sobrevive como APK instalado en /data (copia del usuario/actualización; el de sistema ya no está).
- Presentes: Play (vending, gms), Miracast, HotackSettings, DragonBox, SystemUI, RKMusic. tvserver running, mipsloader RUNNING, prj343x presente.
- Pendiente (prueba física por el usuario): trapecio automático, zoom, HDMI, audio, mando IR, WiFi/BT, Play, cast.


## Launcher: puntos de entrada del proyector (2026-11-25)
Fork de trabajo: `launcher/hy300-launcher/` (copia de `launcher de Gathin23/cleanyourtv`, original sin tocar). Compila con JDK 17 (`JAVA_HOME=/usr/lib/jvm/java-17-openjdk ./gradlew assembleRelease`, ~30 s); APK en `app/build/outputs/apk/release/app-release.apk` (589 KB, minSdk 26). Logs `logs/launcher_build*_20261125.log`.

Probado en vivo en el HY300 Pro (`am start`, solo UI):
- `action.htcsettings.prjsettings` → `com.htc.htcsettings/com.htc.activity.ProjectionActivity`: "Configuración de proyección" con Zoom de pantalla, Modo de proyección, Corrección trapezoidal (y una cuarta).
- `com.softwinner.awsource/.MainActivity` → overlay de fuentes HDMI1/HDMI2/HDMI3/CVBS1/CVBS2.
- `android.cmcc.settings.TV.SETTINGS` → `com.htc.activity.HomeActivity` (inicio de ajustes Hotack).
- `StartActionReceiver` exporta broadcasts `intent.start.{bluetooth,wifi,projectton,signal,othersetting,volume}`: `projectton` no mostró nada visible al probarlo (inconcluso, no usar).
- Teclas físicas de trapecio/foco las gestiona PhoneWindowManager, independientes del launcher.
- Launcher de fábrica: `com.htc.htclauncherhighenglishd08`; pantalla de inicio con Netflix, YouTube, App Store, Aplicaciones, Configuraciones, Archivo, HDMI; reloj e iconos wifi/BT/USB.

Cambios en el fork: `ProjectorActions.java` (filas solo si el firmware tiene esas pantallas), dos filas nuevas en `QuickSettingsActivity` (Proyección, Fuentes), cadenas en/es, `<queries>` para `com.softwinner.awsource`, `com.htc.htcsettings` y la acción de proyección, `input_action=com.softwinner.awsource/.MainActivity`.
Pendiente: instalar como app normal para probar (adb install), tarjetas/dock del HY300, navegación con el mando IR, y solo después instalarlo como Home en la ROM.


## Prueba del launcher instalado como app normal (2026-11-25)
- `adb -s <serial> install -r app-release.apk` OK; arranca con `am start -n com.gathin.tvhome/.MainActivity` (el Home sigue siendo el de fábrica).
- Menú de Entradas lista HDMI1, HDMI2, HDMI3 y CVBS1 (CVBS2 no aparece, pendiente). El botón "Ajustes" abría directamente TvSettings AOSP, sin las filas de proyector; se activó `top_menu=true` y se añadió la fila "Proyección" a `showTopMenu` (MainActivity).
- Menú superior ahora: Entradas, Red, Proyección, Reordenar apps, Ajustes. "Proyección" abre `com.htc.htcsettings/.ProjectionActivity` (verificado con dumpsys).
- Solo aparece la tile de Play Store: faltan tiles del dock/apps (Aplicaciones, Archivo, etc.).
- Pendiente: dock y tiles del HY300 (Archivo=TvdFileManager, Netflix/YouTube si se instalan), mando IR en el launcher, CVBS2, y poner como Home en la ROM.


## Dock del launcher (2026-11-25)
Config del fork: `app_library=true`, `dock_apps` = Play Store, Netflix, YouTube TV, TvdFileManager, MiracastReceiver, Música; `library_apps` precarga Archivos, Miracast, Música, OfficeSuite (tiles solo LAUNCHER, sin leanback); `library_excluded_apps` = hyk_test (factory), htcotaupdate, softwinner.update, storeos, launcher de fábrica. Compilado e instalado como app normal: Home muestra Play Store, Gestor de archivos, Miracast, Música y OfficeSuite. Log `logs/launcher_build4_20261125.log`.
Pendiente: probar con el mando IR real; instalar como app de sistema y Home por defecto en la ROM (imagen etapa 2); CVBS2; Netflix/YouTube se muestran solo si se instalan.


## Etapa 2: launcher como app de sistema (2026-11-25) — preparada, SIN flashear
- Launcher reconstruido con `android:priority="100"` en el filtro HOME (gana al launcher de fábrica sin chooser; antes `resolve-activity` HOME daba ResolverActivity al haber dos Home). Log `logs/launcher_build5_20261125.log`.
- `tools/restore_build_scripts/etapa2_launcher.py`: copia etapa1/system_a a `firmware/etapa2/` e instala `/system/app/HY300Launcher/HY300Launcher.apk` (0644, dir 0755, label `u:object_r:system_file:s0` con NUL, como el resto). e2fsck rc 0, APK idéntico. Log `logs/etapa2_launcher_20261125.log`.
- `etapa2_parche_super.py`: 152 bloques 4K (0.59 MiB), solo system_a; formato offset+viejo+nuevo. `etapa2_aplicar_super.py` aplica y `restore` vuelve a etapa 1.
- El launcher de fábrica (HTCLauncherEN_QZ) se conserva por ahora, con prioridad menor. Se retirará solo tras probar el nuevo con el mando IR.
- Pendiente: flasheo por FEL (requiere confirmación del usuario) y verificar que Home/arranque abren el nuevo launcher.


## Etapa 2 flasheada (2026-11-26)
- Aplicada por FEL/UMS: 152 bloques verificados (`logs/etapa2_aplicar_super_20261125.log`). Arranca bien; `/system/app/HY300Launcher/HY300Launcher.apk` escaneado (versionCode 13).
- LECCIÓN FEL: hay que usar `tools/h713_fel_src/sunxi-tools/sunxi-fel` (soporta H713). El de `/usr/bin` da `usb_bulk_send ERROR -8 Overflow` y deja el FEL colgado. Script de ayuda: `tools/restore_build_scripts/fel_cargar_uboot.sh` (espera un FEL nuevo y carga el U-Boot). Luego `sudo chmod a+rw /dev/sdb` (lo ejecuta el usuario) y desmontar automontajes con `udisksctl unmount`.
- HALLAZGOS: (1) un APK instalado en /data con la misma versión tapa a la copia de sistema: hubo que `pm uninstall com.gathin.tvhome` (quita la actualización y deja la de sistema). (2) `android:priority=100` NO se aplica en /system/app (priority=0 en query-activities): hace falta `priv-app`. `ro.control_privapp_permissions=permissive`, sin riesgo de arranque. (3) Mientras tanto Home se fijó con `cmd package set-home-activity --user 0 com.gathin.tvhome/.MainActivity` (vive en /data; se pierde con wipe).
- Pendiente: mover el launcher a `/system/priv-app/HY300Launcher` en la próxima imagen (así Home por defecto sin ajuste), probar con el mando IR, y retirar HTCLauncherEN_QZ solo después.


## Fase B: OTA, test de fábrica y launcher a priv-app (2026-11-26) — preparada, sin flashear
- El mando IR controla el launcher nuevo (confirmado por el usuario).
- Análisis: HtcOtaUpdate_QZ-V1 (`com.htc.htcotaupdate`, BootReceiver, servicios Download/UpgradeRemind/ReBoot), Update (`com.softwinner.update`, OtaService, AbUpdate) y UpdateService_L010 (`android.rockchip.update.service`, RKUpdateReceiver en BOOT/USB_STATE/CONNECTIVITY_CHANGE, ya corría tras el arranque) son los tres de OTA; todos sharedUserId android.uid.system. Referencias cruzadas: HotackSettings (entradas de actualización, `android.hotack.update.service`, hyk_test), DragonBox (hyk_test y `softwinner.update.ui.AbUpdate` solo como cadenas de manejo de teclas), CloseDialog_L010 (hyk_test), SN_and_MAC (cadena htcotaupdate).
- Prueba en vivo reversible: `pm disable-user --user 0` de los tres + navegación por Hotack (Acerca del dispositivo → Actualización manual/en línea): abre SystemUpdateActivity de Hotack, el botón "Actualización" no hace nada, sin FATAL ni ActivityNotFound; com.htc.htcsettings sigue vivo. Conclusión: se pueden borrar sin romper Hotack.
- Imagen `firmware/etapa3/` (`tools/restore_build_scripts/etapa3_fase_b.py`, logs `logs/etapa3_*_20261126.log`): borra los 3 OTA + HYK_TEST_T08-V2 (test de fábrica) y mueve el launcher a `/system/priv-app/HY300Launcher` (la prioridad HOME 100 solo se respeta en priv-app; `ro.control_privapp_permissions=permissive`). e2fsck rc 0. Parche: 181 bloques 4K (166 system + 15 product), `etapa3_aplicar_super.py` (y `restore` vuelve a etapa 2).
- Nota: HTCLauncherEN_QZ y StoreOS son apps de /data (no están en la imagen); retirarlos con `pm uninstall` cuando se decida.
- Mientras no se flashee, los 3 OTA están desactivados en vivo (package-restrictions en /data).


## Fase B flasheada y verificada (2026-11-26)
- 181 bloques aplicados por FEL/UMS (`logs/etapa3_aplicar_super_20261126.log`). Arranca (boot_completed=1), 84 paquetes.
- Verificado por adb: OTA x3 y HYK_TEST ya no existen; launcher en `/system/priv-app/HY300Launcher`; `query-activities` HOME da priority=100 para `com.gathin.tvhome` (stock 0, FallbackHome -1000) → Home por defecto desde la ROM, y la tecla Home abre el launcher nuevo. tvserver y vendor.tv-input corriendo.
- Pendiente: retirar HTCLauncherEN_QZ y StoreOS (apps de /data, `pm uninstall`), pruebas físicas del usuario (trapecio, zoom, HDMI, audio, WiFi/BT), siguiente etapa.


## Launcher de fábrica y StoreOS retirados (2026-11-26)
- Usuario confirma pruebas físicas OK tras la fase B. `pm uninstall` quitó solo la actualización de /data: HTCLauncherEN_QZ y StoreOS TIENEN copia en la imagen (`/system/app/HTCLauncherEN_QZ`, `/system/app/StoreOS`; antes se creía que solo estaban en /data). Se retiraron con `pm uninstall --user 0` (vive en /data, reversible con `cmd package install-existing`). Home: solo `com.gathin.tvhome` + FallbackHome.
- Pendiente para la próxima imagen: borrarlas de system_a (junto con otros cambios) para que un wipe no las resucite.


## Recovery propio: instalación sin FEL (2026-11-26)
- Hallazgo: `ro.boot.force_normal_boot=1`. El `boot_a` con el recovery v10 sirve a la vez para Android y para recovery (esquema recovery-as-boot; en arranque normal se pasa al sistema desde el first-stage init). Por eso NO existe ni hace falta una partición `recovery` aparte (crearla exigiría tocar la GPT). El "recovery propio" ya es v10 en boot_a.
- Herramienta nueva: `tools/restore_build_scripts/recovery_aplicar_parche.py etapaN [check|apply|restore]`. Se ejecuta con el proyector en recovery (`adb reboot recovery`): adb root, comprueba que mmcblk0p9 es `super` con 5242880 sectores, empuja old/new/offsets a /tmp y aplica con `dd` en el dispositivo, con comprobación previa (cada bloque debe ser el viejo o el nuevo) y verificación posterior (drop_caches). Sin FEL, sin clip, sin sudo.
- Prueba real 2026-11-26: restore etapa3→etapa2 (181 bloques, OK) y apply etapa3 (181 bloques, OK), reinicio a Android: arranca, launcher en priv-app, Home → com.gathin.tvhome, 0 paquetes OTA/test. Logs `logs/recovery_{check,restore,apply}_etapa3_20261126.log`.
- Limitaciones: solo parchea bloques de `super` (suficiente mientras system/product mantengan tamaño); no toca boot_a (si se rompe boot_a hace falta FEL), vbmeta ni GPT. Ruta de seguridad: boot_a intacto = siempre se puede volver al recovery.
- Nota: el primer `resolve-activity` tras el arranque dio FallbackHome durante unos segundos; después resuelve bien.


## Etapa 4 - Limpieza Android 11 (2026-11-26)
- Borrados de system_a: `/system/app/HTCLauncherEN_QZ` y `/system/app/StoreOS` (ya ocultos para user 0; asi un wipe no los resucita). product_a sin cambios.
- Parche de 14 bloques de super (`firmware/etapa4/parche_super.bin`), e2fsck OK. Scripts: `etapa4_limpieza.py`, `etapa4_parche_super.py`.
- Aplicado desde el recovery propio sin FEL: `recovery_aplicar_parche.py etapa4 check|apply` -> verificacion 14/14, arranque OK, Home = com.gathin.tvhome, Hotack presente.
- Revertir: `recovery_aplicar_parche.py etapa4 restore` (vuelve a etapa 3).
- Pendiente: etapa 5 con residuales (CloseDialog_L010, ExpandSDK, SN_and_MAC, PrintSpooler...) tras comprobar dependencias; luego U-Boot nuevo + Android 12.


## Hardware fisico real y Etapa 5 (2026-11-26)
- Segun el usuario el proyector solo tiene 1 HDMI, 1 USB, 1 jack de 3.5 mm que es SALIDA de auriculares (icono de cascos), boton de encendido y agujero FEL. HDMI2/HDMI3 (HW2/HW3) y CVBS (HW4, "CVBS1/CVBS2" de AwSource) no tienen conector. AwSource abre AwLiveTv con la fuente; CVBS2 no mapea a ninguna entrada (toast de error): AwSource y AwLiveTv se conservan.
- Launcher v14: `input_sources` oculta HW2, HW3, HW4 en el menu Entradas (solo HDMI1).
- Etapa 5: borrados `HTMLViewer`, `PrintSpooler`, `HtcOfficeSuite` + launcher v14 en priv-app. 120 bloques (106 system, 14 product), aplicado desde recovery sin FEL, verificado 120/120, arranque OK. Revertir: `recovery_aplicar_parche.py etapa5 restore`.
- Observacion: tras el flasheo `dumpsys package` sigue mostrando versionCode 13 aunque el APK en /system es el v14 (sha256 identico); PMS conserva la cache del paquete. Los recursos se leen del archivo, asi que el config nuevo aplica.
- Pendiente de revisar con criterio "solo lo necesario para el hardware": CompanionDeviceManager, ImageParser, TvdVideo, RKMusic, CloseDialog, ExpandSDK, SN_and_MAC, PackageOverride (hay que comprobar dependencias antes). Luego U-Boot nuevo + Android 12.


## Etapa 6 - HDMI1 directo (2026-11-26)
- Problema: OK sobre HDMI1 en Entradas abria el panel de AwSource (HDMI1-3 + CVBS) porque `input_action` apuntaba a esa actividad.
- AwLiveTv (`com.softwinner.awlivetv/.MainActivity`) lee el extra String `input_source` ("HDMI1", "CVBS1"...) y sintoniza la fuente (`otherIntentSource` en su log). Se abre directo con `am start -n ... --es input_source HDMI1`.
- Launcher v15 (versionCode 15): `input_direct` en config.xml = `componente|extra|HW1=HDMI1`; `openInputDirect()` se llama antes del resto en `openInput()`.
- Etapa 6: solo cambia el APK del launcher (149 bloques de system_a), aplicada desde recovery, verificada 149/149. Probado con el mando virtual: tuerca > Entradas > HDMI1 > OK salta directo a HDMI1 (log `updateSource HDMI1`). Revertir: `recovery_aplicar_parche.py etapa6 restore`.
- Aviso: `dumpsys package` sigue mostrando versionCode=13 tras actualizar el APK en /system sin cambio de fingerprint (PMS conserva su registro), pero el codigo y los recursos que corren son los del archivo (v15). No fiarse de dumpsys para la version; comprobar el sha256 del APK.
- Aviso 2: un comando python con `open(f,'w').write(open(f).read()...)` vacio app/build.gradle; restaurado desde `~/cleanyourtv/launcher`. Hacer siempre lectura primero.
