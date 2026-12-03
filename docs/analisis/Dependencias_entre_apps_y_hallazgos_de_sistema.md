---
tags: [hy300, fase1, dependencias, debloat, root, seguridad]
fecha: 2026-11-24
---
# Dependencias entre apps y hallazgos de sistema

Continua [[Analisis - EventUploadService y ExpandSDK]]. Parte de [[HY300Pro]].
Metodo: se extrajeron `framework`, `etc` y `bin` de system/vendor/product a `firmware/actual_sistema/` (172 MB) y se buscaron referencias cruzadas con `scripts/find_refs.sh` (rg sobre ficheros, `classes*.dex` de cada APK/JAR y manifiestos con `aapt`). Resultados en `logs/refs_expandsdk_eventupload.txt` y `logs/refs_otros_candidatos.txt`.

## 1) `com.htc.eventuploadservice` y `com.htc.expandsdk`: sin dependencias duras
- Ningun otro APK, ni `services.jar`, ni los `init.rc` los referencian.
- Solo aparecen en dos listas blancas de memoria: `system/etc/lmkd_whitelist` y `vendor/etc/awbms_config` (apps que el gestor de memoria/segundo plano de Allwinner no debe cerrar). Quitar las apps deja entradas huerfanas inofensivas (se pueden limpiar).
- Ademas, `HTCLauncherEN_QZ` (1 vez) y `StoreOS` (3 veces) contienen la cadena `aodintech`: hablan con la misma nube del fabricante.
- `ExpandSDK` nombra `com.htc.screensaver` y `com.htc.storeos` en su codigo.
=> Candidatos de bajo riesgo. Quitarlos no deberia romper hardware.

## 2) El framework (`services.jar`) esta parcheado con nombres del fabricante
Contiene listas fijas de paquetes/actividades `com.htc.*`: `closedialog`, `htcsettings`, `htcsettings_keda` (+ `CorrectionActivity`), `luminaos` (+ `CorrectionActivity`), `hyk_test`, `htcpublicsettings`, `storeos.MainActivity`, `softwinner.agingdragonbox`, `softwinner.update.ui.AbUpdate`, `softwinner.tvvolume`, `softwinner.awlivetv`, etc.
- **Las `CorrectionActivity` son las pantallas de correccion de trapecio (keystone):** no tocar `HotackSettings`/`htcsettings`.
- Hay un mensaje "becase com.htc.hyk_test app!": el sistema trata de forma especial a la app de pruebas de fabrica.
- Consecuencia: al quitar `StoreOS`, `closedialog`, `hyk_test`, `Update` o las `Dragon*` hay que comprobar que el framework no falle al buscar esos paquetes (probablemente tolera su ausencia, **sin verificar**).

## 3) Dependencias entre apps del fabricante
- `StoreOS`, `HTCLauncherEN_QZ`, `DragonBox`, `ExpandSDK` se nombran entre si.
- `HotackSettingsT08_QZ` referencia los actualizadores `android.rockchip.update.service`, `com.htc.htcotaupdate`, `com.softwinner.update` y `hyk_test` (probablemente el menu de actualizacion de Ajustes).
- `product/etc/hideApp.ini`: `appsFilter` lista `htcsettings`, `htcotaupdate`, etc. (apps ocultas del gestor de aplicaciones).
- `product/etc/config.ini`: rutas de WiFi y Bluetooth apuntan a `com.htc.htcsettings/...` -> **`htcsettings` es imprescindible**.
- `prop.default`: `prop.htc.settings=com.htc.htcpublicsettings`, `ro.build.user=hotack`.
- `HTCLauncherEN_QZ` es el launcher por defecto: si se quita hay que dejar otro launcher.

## 4) `appsdisable`
Script de shell (`/system/bin/appsdisable`) lanzado por `appsdisable.rc` en `sys.boot_completed=1`; una sola vez (`global start_disable`) desactiva con `pm disable` los receivers BOOT_COMPLETED de paquetes `com.google.android`. Es el mecanismo del fabricante para frenar los servicios de Google en el arranque.

## 5) Hallazgo de seguridad: `qw`, un demonio `su` como root
- `/system/bin/qw` (ELF ARM 32 bit estatico, 388 KB), `root:shell`, modo 0755. `system/etc/init/qw.rc`: `service qw /system/bin/qw --daemon`, `user root`, `class core`. En el aparato vivo `init.svc.qw = running`.
- Las cadenas muestran que es un `su` tipo Koush Superuser (`Usage: su [options]`, `Allowing root/system/radio.`, `com.koushikdutta.superuser`).
- Tiene tipo SELinux propio `qw_exec` (`vendor_file_contexts`). No existe `/system/bin/su` ni `/system/xbin/su`.
- Al ser `group shell` y ejecutable, **podria dar root al usuario de `adb shell`**, pese a `ro.secure=1`. **NO LO HE PROBADO NI EJECUTADO.**
- Implicaciones: (a) posible via de root sin Magisk ni flashear; (b) es una puerta trasera de fabrica a tener en cuenta en una ROM limpia.

## Siguiente
1. Decidir si se prueba `qw` (accion que escala privilegios; pedir confirmacion explicita).
2. Analizar `StoreOS`, `HtcOtaUpdate`, `UpdateService_L010`, `Update`, `HTCLauncherEN_QZ`.
3. Inventariar tambien `/system_ext`, `/vendor/app` y `/odm`: el inventario actual solo cubre `/system/app`, `/system/priv-app` y `/product`.
4. Revisar el ramdisk de `boot_a`/`vendor_boot_a` y `lmkd`/`awbms_config` completos.
