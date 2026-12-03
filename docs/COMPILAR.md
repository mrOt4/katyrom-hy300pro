# Compilar la ROM

El repositorio lleva los fuentes propios y los parches. **No lleva** binarios de terceros ni de fábrica: hay que aportarlos. Hace falta Linux, `podman`, unos 250 GB libres y bastante paciencia. Estos pasos describen cómo se compiló la 1.0; no se han repetido desde un clon limpio del repositorio.

## 1. Estructura y contenedor

```sh
podman build -t hy300-aosp12 -f rom/Containerfile rom
mkdir aosp12 claves
podman run --rm -v $PWD/aosp12:/src -v $PWD/rom:/scripts:ro hy300-aosp12 bash /scripts/sync.sh
```

## 2. Claves de firma propias

Genera `releasekey`, `platform`, `shared`, `media` y `networkstack` (`.pk8` y `.x509.pem`) con `aosp12/development/tools/make_key`, dentro de `claves/`. **No las subas nunca a un repositorio.**

## 3. Launcher

```sh
cd launcher && ./gradlew assembleRelease      # JDK 17 y Android SDK
cp app/build/outputs/apk/release/app-release.apk ../rom/hy300/launcher/HY300Launcher.apk
```

El fondo de pantalla del repositorio es un degradado de relleno, distinto del de la imagen publicada.

## 4. Archivos que tienes que aportar (en `rom/hy300/`)

Del firmware de **tu propio** proyector (particiones `system` y `vendor` de fábrica):

- `blobs/libadecoder.so`
- `fsbin/`: `fsck.exfat`, `mount.exfat`, `ntfs-3g`, `ntfs-3g.probe`
- `hdmi/system/app/AwLiveTv/AwLiveTv.apk`
- `hdmi/system/priv-app/VideoInputService/VideoInputService.apk`
- `hdmi/system/framework/com.softwinner.tv.jar`
- `hdmi/system/lib/`: `libaw_sdi.so`, `libcdx_base.so`, `libcvbs_jni.so`, `libhalcpucomm.so`, `libhaldisplay.so`, `libhalspi.so`, `libhdmi_jni.so`, `libtinyxml_trid.so`, `libUtility.so`, `vendor.aw.homlet.tvsystem.tvserver@1.0.so`
- `hdmi/system/system_ext/apex/com.android.vndk.v30/lib/android.hardware.tv.input@1.0.so`
- `hdmi/system/etc/`: permisos y `sysconfig` de esas apps

Las dos APK HDMI vienen firmadas con las claves de prueba: guárdalas en `rom/hy300_hdmi_original_testkeys/` y refírmalas con `rom/firmar_fabrica.sh` (`HY300_CLAVES=ruta/a/claves`).

Google (de un paquete GApps para Android TV 12 arm), en `gapps/system/`: `PrebuiltGmsCorePano`, `Tubesky`, `GoogleServicesFramework`, `GooglePartnerSetup` y sus XML de permisos.

Apps libres, descargadas de su origen oficial:

- `media/HY300VLC.apk` (VLC 3.7.1 armeabi-v7a) y sus bibliotecas en `media/HY300VLC/`
- `media/HY300CastBay.apk` (CastBay 1.11.0 de F-Droid) y sus bibliotecas en `media/HY300CastBay/`
- `smarttube/system/product/app/HY300SmartTube/` (APK y `lib/arm/`)

## 5. Compilar

```sh
podman run --rm --network=none -v $PWD/aosp12:/src \
  -v $PWD/claves:/src/device/hy300/claves:ro -v $PWD/rom:/scripts:ro \
  hy300-aosp12 bash /scripts/build_tv.sh
```

Debe terminar en `[build_tv] FIN rc=0`. La imagen queda en `aosp12/out/target/product/generic/system.img` (máximo 1.297.350.656 bytes).
