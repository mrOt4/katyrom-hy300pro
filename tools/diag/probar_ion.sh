#!/bin/bash
# Prueba en memoria (Android 12 TV): los .ogg fallan de forma intermitente porque la cabecera llega vacia al
# decodificador por software. Hipotesis: con la mascara por defecto (todos) los bufers ION salen de la reserva
# CMA y sin cache. Prueba en dos pasos: 1) solo el monton "system" (mascara 1); 2) ademas, con cache (flags 1).
# Uso: probar_ion.sh CARPETA_DE_LOG
# No escribe en la eMMC: son dos propiedades no persistentes; reiniciar el proyector las borra.
# Reinicia media.swcodec y mediaserver. Requiere permiso del usuario.
set -eu
out=${1:?falta la carpeta de log}
base=ro.com.android.media.swcodec.ion
mkdir -p "$out"
exec > >(tee "$out/prueba.log") 2>&1
paso() { echo "=== $(date +%T) $*"; }
medir() {
    adb shell 'ok=0; n=0
      for f in /system/product/media/audio/ui/*.ogg /system/product/media/audio/alarms/Alarm_Beep_02.ogg; do
        r=""
        for i in 1 2 3 4 5; do
          b=$(timeout 15 stagefright -a $f 2>&1 | grep -o "total of [0-9]* bytes" | grep -o "[0-9]*")
          r="$r ${b:-colgado}"; n=$((n+1)); [ "${b:-0}" -gt 0 ] 2>/dev/null && ok=$((ok+1))
        done
        echo "$(basename $f):$r"
      done
      echo "con sonido: $ok de $n"; grep -E "^Cma" /proc/meminfo; cat /sys/class/thermal/thermal_zone0/temp'
}
reiniciar() {
    adb logcat -c || true
    adb shell "setprop ctl.restart media.swcodec"
    sleep 3
    adb shell "setprop ctl.restart media"
    sleep 20
}
poner() {
    adb shell "setprop $base.$1 $2"
    [ "$(adb shell getprop $base.$1)" = "$2" ] || { echo "no quedo puesta $base.$1"; exit 1; }
}

paso "adb root"
adb root
timeout 30 adb wait-for-device
for p in heapmask flags; do
    [ -z "$(adb shell getprop $base.$p)" ] || { echo "$base.$p ya estaba puesta: reinicia antes"; exit 1; }
done
paso "antes de cambiar nada"
medir
paso "paso 1: heapmask=1"
poner heapmask 1
reiniciar
medir
timeout 30 adb logcat -d > "$out/logcat_paso1.txt" 2>&1 || true
grep -m3 "Default ION" "$out/logcat_paso1.txt" || echo "(sin linea 'Default ION')"
paso "paso 2: heapmask=1 y flags=1"
poner flags 1
reiniciar
medir
timeout 30 adb logcat -d > "$out/logcat_paso2.txt" 2>&1 || true
grep -m3 "Default ION" "$out/logcat_paso2.txt" || echo "(sin linea 'Default ION')"
paso "fin: adb unroot. Para deshacer todo: adb reboot"
adb unroot || true
