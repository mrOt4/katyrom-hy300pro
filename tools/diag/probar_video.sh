#!/bin/bash
# Prueba en memoria (Android 12 TV): el motor de video de fabrica (/vendor/lib/libVE.so) comprueba una firma
# dentro de /system/lib/libadecoder.so. Si el archivo falta, el primer decodificador falla y el siguiente se
# queda colgado, con toda la decodificacion de medios (sonidos y video).
# Uso: probar_video.sh LIBADECODER LIBVE_ORIGINAL VIDEO_H264 CARPETA_DE_LOG
# No escribe en la eMMC: todo va a un tmpfs en /mnt/ve. Como /system es de solo lectura y no se puede crear
# alli un archivo, para la prueba se monta encima de libVE.so una copia que lee la libreria en /mnt/ve (solo
# cambia esa ruta). Reiniciar el proyector (o desenchufarlo) lo deshace todo.
# Reinicia el servicio OMX del vendor y mediaserver. Requiere permiso del usuario.
set -eu
lib=${1:?falta libadecoder.so}
ve=${2:?falta libVE.so original}
video=${3:?falta el video de prueba}
out=${4:?falta la carpeta de log}
dest=/mnt/ve
vendor_ve=/vendor/lib/libVE.so
mkdir -p "$out"
exec > >(tee "$out/prueba.log") 2>&1
paso() { echo "=== $(date +%T) $*"; }
suma() { timeout 20 adb shell sha256sum "$1" | cut -d' ' -f1; }
cuenta() { grep -c "$1" "$out/logcat.txt" || true; }
volcar() { timeout 30 adb logcat -d > "$out/logcat.txt" 2>&1 || true; }
estado() { adb shell 'echo "omx $(pidof media.codec) mediaserver $(pidof mediaserver)"; cat /sys/class/thermal/thermal_zone0/temp'; }

paso "preparar la copia de libVE con la ruta de prueba (en el PC)"
python3 -I - "$ve" "$out/libVE_prueba.so" <<'EOF'
import sys
datos = open(sys.argv[1], "rb").read()
viejo = b"/system/lib/libadecoder.so\0"
nuevo = b"/mnt/ve/libadecoder.so".ljust(len(viejo), b"\0")
assert datos.count(viejo) == 1, "la ruta no aparece exactamente una vez"
salida = datos.replace(viejo, nuevo)
assert len(salida) == len(datos)
open(sys.argv[2], "wb").write(salida)
EOF

paso "adb root"
adb root
timeout 30 adb wait-for-device
paso "estado previo"
estado
[ "$(suma $vendor_ve)" = "$(sha256sum "$ve" | cut -d' ' -f1)" ] || { echo "libVE del equipo no es la esperada (o ya hay un montaje)"; exit 1; }
paso "copiar a tmpfs"
adb shell "mkdir -p $dest && mount -t tmpfs -o size=8m,mode=755 tmpfs $dest"
adb push "$lib" $dest/libadecoder.so
adb push "$out/libVE_prueba.so" $dest/libVE.so
adb push "$video" $dest/prueba.mp4
adb shell "chown root:root $dest/* && chmod 644 $dest/* && chcon u:object_r:system_lib_file:s0 $dest/libadecoder.so && chcon u:object_r:vendor_file:s0 $dest/libVE.so"
[ "$(suma $dest/libadecoder.so)" = "$(sha256sum "$lib" | cut -d' ' -f1)" ] || { echo "la copia de libadecoder no coincide"; exit 1; }
[ "$(suma $dest/libVE.so)" = "$(sha256sum "$out/libVE_prueba.so" | cut -d' ' -f1)" ] || { echo "la copia de libVE no coincide"; exit 1; }
paso "montar libVE de prueba y reiniciar OMX y mediaserver"
adb shell "mount --bind $dest/libVE.so $vendor_ve"
[ "$(suma $vendor_ve)" = "$(suma $dest/libVE.so)" ] || { echo "el montaje no coincide"; exit 1; }
adb logcat -c || true
adb shell "setprop ctl.restart vendor.media.omx"
sleep 3
adb shell "setprop ctl.restart media"
sleep 30
paso "comprobaciones tras el reinicio de los servicios"
estado
adb shell 'p=$(pidof media.codec); echo "montaje visto por omx ($p): $(grep -c libVE.so /proc/$p/mounts)"'
volcar
echo "firma correcta: $(cuenta 'Digests match')   firma fallida: $(cuenta 've decrypt audio lib failed')"
paso "decodificar un sonido del sistema (limite 40 s)"
rc=0
timeout 40 adb shell stagefright -a /system/product/media/audio/alarms/Alarm_Beep_02.ogg > "$out/sonido.txt" 2>&1 || rc=$?
echo "rc=$rc"; tail -n 5 "$out/sonido.txt"
paso "decodificar el video H.264 720p sin mostrarlo (limite 60 s)"
rc=0
timeout 60 adb shell stagefright $dest/prueba.mp4 > "$out/video.txt" 2>&1 || rc=$?
echo "rc=$rc"; tail -n 8 "$out/video.txt"
paso "resumen"
estado
volcar
echo "firma correcta: $(cuenta 'Digests match')   firma fallida: $(cuenta 've decrypt audio lib failed')"
echo "decodificadores de hardware creados: $(cuenta 'OmxDecoderCreate\.')"
echo "cierres de procesos: $(cuenta 'Fatal signal')"
paso "fin: adb unroot. Para deshacer todo: adb reboot"
adb unroot || true
