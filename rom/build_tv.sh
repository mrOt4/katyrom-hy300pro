#!/bin/bash
# Dentro del contenedor: compila la system de Android TV 12 (aosp_tv_arm-userdebug) con los ajustes del HY300
# (version final, sin diagnostico). Se detiene si quedan menos de 15 GB libres.
# Requiere /scripts/hy300/bootanimation.zip y las claves propias en /src/device/hy300/claves.
cd /src || exit 1
export NINJA_HIGHMEM_NUM_JOBS=1
O=out/target/product/generic

# claves propias: sin ellas se firmaria con las publicas de prueba
for k in releasekey platform shared media networkstack; do
    [ -f device/hy300/claves/$k.pk8 ] || { echo "[build_tv] faltan las claves (montar en device/hy300/claves)"; echo "[build_tv] FIN rc=1"; exit 1; }
done
mkdir -p device/hy300/keylayout
cp /scripts/hy300/hy300_extra.mk /scripts/hy300/hy300.rc /scripts/hy300/bootanimation.zip device/hy300/ || exit 1
cp /scripts/hy300/keylayout/*.kl device/hy300/keylayout/ || exit 1
mkdir -p device/hy300/launcher
cp /scripts/hy300/launcher/* device/hy300/launcher/ || exit 1
mkdir -p device/hy300/irmouse
cp /scripts/hy300/irmouse/* device/hy300/irmouse/ || exit 1
# tecla source del mando: la recibe el launcher, que abre la entrada HDMI
g=device/google/atv/overlay/TvFrameworkOverlay/res/xml/global_keys.xml
sed -i 's#keyCode="KEYCODE_TV_INPUT" component="[^"]*"#keyCode="KEYCODE_TV_INPUT" component="com.gathin.tvhome/.SourceKeyReceiver"#' $g
grep -q 'com.gathin.tvhome/.SourceKeyReceiver' $g || exit 1
# tecla de trapecio (codigo 134 -> BUTTON_16): la atiende el mismo receptor
grep -q 'KEYCODE_BUTTON_16' $g ||
    sed -i 's#^</global_keys>#    <key keyCode="KEYCODE_BUTTON_16" component="com.gathin.tvhome/.SourceKeyReceiver" />\n</global_keys>#' $g
grep -q 'KEYCODE_BUTTON_16' $g || exit 1
mkdir -p device/hy300/media
cp -r /scripts/hy300/media/. device/hy300/media/ || exit 1
f=device/google/atv/products/aosp_tv_arm.mk
grep -q 'device/hy300/hy300_extra.mk' $f ||
    sed -i '/^PRODUCT_NAME := aosp_tv_arm/i $(call inherit-product-if-exists, device/hy300/hy300_extra.mk)\n' $f
grep -q 'device/hy300/hy300_extra.mk' $f || exit 1
# Nombre del equipo y tipo televisor (atv_emulator_vendor.mk lo marca como emulador)
grep -q '^PRODUCT_CHARACTERISTICS := tv' $f ||
    sed -i '/^PRODUCT_NAME := aosp_tv_arm/i PRODUCT_CHARACTERISTICS := tv\n' $f
sed -i 's/^PRODUCT_MODEL := .*/PRODUCT_MODEL := HY300 Pro/' $f
grep -q '^PRODUCT_CHARACTERISTICS := tv' $f && grep -q '^PRODUCT_MODEL := HY300 Pro' $f || exit 1
# propiedades con espacios o que deben ganar al vendor: product.prop de la placa generica
cp /scripts/hy300/product.prop build/make/target/board/generic/product.prop || exit 1

# parches propios sobre frameworks/native (trapecio y escritorio YUV); solo si aun no estan puestos
bash /scripts/aplicar_parches.sh frameworks/native /scripts/patches/frameworks_native-*.patch ||
    { echo "[build_tv] FIN rc=1"; exit 1; }
# audio: no llamar a get_audio_port, que el HAL de fabrica no tiene
# ion: memoria de Codec2 con cache; sin ella los sonidos .ogg fallan a ratos con el nucleo de fabrica
bash /scripts/aplicar_parches.sh frameworks/av /scripts/patches/frameworks_av-*.patch ||
    { echo "[build_tv] FIN rc=1"; exit 1; }
# volumen: enviar al HAL de fabrica cada paso del volumen multimedia, como hacia Android 11
bash /scripts/aplicar_parches.sh frameworks/base /scripts/patches/frameworks_base-*.patch ||
    { echo "[build_tv] FIN rc=1"; exit 1; }
# bluetooth: cancelar la peticion de nombre sin respuesta; si no, el chip rechaza las siguientes
bash /scripts/aplicar_parches.sh system/bt /scripts/patches/system_bt-*.patch ||
    { echo "[build_tv] FIN rc=1"; exit 1; }
# HDMI: aviso HIDL ampliado de 92 bytes, como el HAL de fabrica (con frameworks_base y native -zzhdmi)
bash /scripts/aplicar_parches.sh hardware/interfaces /scripts/patches/hardware_interfaces-*.patch ||
    { echo "[build_tv] FIN rc=1"; exit 1; }

# pendrives exFAT y NTFS: vold los monta con las herramientas FUSE de fabrica
bash /scripts/aplicar_parches.sh system/vold /scripts/patches/system_vold-*.patch ||
    { echo "[build_tv] FIN rc=1"; exit 1; }

source build/envsetup.sh
lunch aosp_tv_arm-userdebug || exit 1
( while true; do
    libre=$(df --output=avail -BG /src | tail -1 | tr -dc 0-9)
    echo "[guardia] libre=${libre}G $(date +%H:%M)"
    if [ "$libre" -lt 15 ]; then echo "[guardia] menos de 15 GB libres: se detiene la compilacion"; pkill -f soong_ui; pkill ninja; exit 1; fi
    sleep 120
  done ) &
G=$!
trap 'kill $G 2>/dev/null' EXIT

# No pedir el objetivo file_contexts.bin: deja una copia en la raiz sin etiqueta y la imagen falla.
# La system ya lo regenera (con la etiqueta de /Reserve0) como dependencia.
rm -rf $O/root/file_contexts.bin $O/root/Reserve0
# El launcher propio sustituye al de ejemplo: una compilacion incremental dejaria sus archivos en la salida.
rm -rf "${O:?}/system/product/priv-app/TvSampleLeanbackLauncher"
rm -f "${O:?}/system/product/etc/permissions/com.example.sampleleanbacklauncher.xml"
nice -n 10 build/soong/soong_ui.bash --make-mode -j6 systemimage checkvintf || { echo "[build_tv] FIN rc=1"; exit 1; }
cp $O/system.img $O/system_base.img || exit 1
# puntos de montaje que exige el fstab del vendor (raiz del sistema)
mkdir -p $O/root/Reserve0 || exit 1
# version final: sin diagnostico ni clave ADB de desarrollo (restos de compilaciones anteriores incluidos)
rm -f "${O:?}/system/etc/init/hy300_diag.rc" "${O:?}/system/etc/hy300_diag.sh" "${O:?}/system/etc/hy300_adbkey.pub"
# pantallas del emulador: viene de la base de ejemplo y no sirve en el equipo
rm -rf "${O:?}/system/system_ext/priv-app/MultiDisplayProvider"
# video: libVE.so del vendor comprueba la firma de esta libreria de la system de fabrica; sin ella se cuelga
# la decodificacion de medios. Va copiada aqui porque PRODUCT_COPY_FILES no admite binarios ELF.
cp /scripts/hy300/blobs/libadecoder.so $O/system/lib/libadecoder.so || exit 1
# HDMI: bibliotecas, apps y permisos de fabrica (hy300/hdmi/system es una copia parcial de /system).
# Sustituye la copia VNDK 30 de android.hardware.tv.input@1.0, que usa el HAL del vendor, por la de fabrica.
v=system_ext/apex/com.android.vndk.v30/lib/android.hardware.tv.input@1.0.so
[ -f $O/system/$v ] || { echo "[build_tv] no existe $v: ha cambiado la ruta de la VNDK 30"; echo "[build_tv] FIN rc=1"; exit 1; }
cp -r -P --remove-destination /scripts/hy300/hdmi/system/. $O/system/ || exit 1
cmp /scripts/hy300/hdmi/system/$v $O/system/$v || exit 1
# herramientas exFAT/NTFS de fabrica (ELF: van copiadas aqui, como libadecoder.so)
for b in fsck.exfat mount.exfat ntfs-3g ntfs-3g.probe; do
    cp /scripts/hy300/fsbin/$b $O/system/bin/$b && chmod 755 $O/system/bin/$b || exit 1
done
# Google Play (minimo de MindTheGapps): APK sin tocar, para conservar su firma
cp -r --remove-destination /scripts/hy300/gapps/system/. $O/system/ || exit 1
# SmartTube oficial (firma del desarrollador, se actualiza solo); sus bibliotecas van extraidas al lado
cp -r --remove-destination /scripts/hy300/smarttube/system/. $O/system/ || exit 1
nice -n 10 build/soong/soong_ui.bash --make-mode -j6 snod
rc=$?
echo "[build_tv] FIN rc=$rc"
ls -l $O/system.img $O/system_base.img
df -h /src
exit $rc
