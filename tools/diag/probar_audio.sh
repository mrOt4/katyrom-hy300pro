#!/bin/bash
# Prueba en memoria (Android 12 TV): libaudiohal@6.0 que no llama a get_audio_port (el HAL de fabrica no
# la tiene y su servicio se cierra al conectar un auricular). Parche frameworks_av-audio.
# Uso: probar_audio.sh LIBRERIA CARPETA_DE_LOG
# No escribe en la eMMC: la libreria va a un tmpfs, se monta encima de la de /system/lib y la propiedad
# no es persistente. Reiniciar el proyector (o desenchufarlo) lo deshace todo.
# Reinicia audioserver. Requiere permiso del usuario.
set -eu
lib=${1:?falta la libreria}
out=${2:?falta la carpeta de log}
prop=ro.hy300.audio.no_get_audio_port
dest=/mnt/hy300audio
sys=/system/lib/libaudiohal@6.0.so
mkdir -p "$out"
exec > >(tee "$out/prueba.log") 2>&1
paso() { echo "=== $(date +%T) $*"; }
suma() { timeout 20 adb shell sha256sum "$1" | cut -d' ' -f1; }
caidas() { grep -c 'Fatal signal.*audio.service' "$1" || true; }

paso "adb root"
adb root
timeout 30 adb wait-for-device
paso "estado previo"
adb shell "ls -lZ $sys; getprop $prop; pidof audioserver android.hardware.audio.service; cat /sys/class/thermal/thermal_zone0/temp"
if adb shell mount | grep -q " $sys "; then echo "ya hay un montaje sobre $sys: reinicia antes"; exit 1; fi
paso "copiar a tmpfs y montar"
adb shell "mkdir -p $dest && mount -t tmpfs -o size=2m,mode=755 tmpfs $dest"
adb push "$lib" "$dest/libaudiohal@6.0.so"
adb shell "chown root:root $dest/libaudiohal@6.0.so && chmod 644 $dest/libaudiohal@6.0.so && chcon u:object_r:system_lib_file:s0 $dest/libaudiohal@6.0.so"
local_sum=$(sha256sum "$lib" | cut -d' ' -f1)
[ "$(suma $dest/libaudiohal@6.0.so)" = "$local_sum" ] || { echo "la copia no coincide"; exit 1; }
adb shell "mount --bind $dest/libaudiohal@6.0.so $sys"
[ "$(suma $sys)" = "$local_sum" ] || { echo "el montaje no coincide"; exit 1; }
paso "activar la propiedad y reiniciar audioserver"
adb shell "setprop $prop true"
[ "$(adb shell getprop $prop)" = "true" ] || { echo "la propiedad no quedo puesta"; exit 1; }
adb logcat -c || true
adb shell "setprop ctl.restart audioserver"
sleep 45
paso "comprobaciones"
timeout 30 adb logcat -d > "$out/logcat.txt" 2>&1 || true
echo "cierres del servicio de audio en 45 s: $(caidas "$out/logcat.txt")"
adb shell 'p=$(pidof audioserver); echo "audioserver $p"; grep -m1 "libaudiohal@6.0.so" /proc/$p/maps; echo "audio.service $(pidof android.hardware.audio.service)"; cat /sys/class/thermal/thermal_zone0/temp'
sleep 20
adb shell 'echo "20 s despues: audioserver $(pidof audioserver), audio.service $(pidof android.hardware.audio.service)"'
timeout 30 adb logcat -d > "$out/logcat.txt" 2>&1 || true
echo "cierres acumulados: $(caidas "$out/logcat.txt")"
paso "fin: adb unroot. Para deshacer todo: adb reboot"
adb unroot || true
