#!/bin/bash
# Prueba (Android 12 TV) de la libcodec2_vndk.so parcheada (memoria ION con cache) sin tocar el sistema:
# compara, alternando, stagefright con la libreria del equipo (A) y con la nueva (B, por LD_LIBRARY_PATH).
# La comparacion va sin registro de reservas para no cambiar el ritmo; solo la muestra previa usa ionshim.
# Uso: probar_codec2.sh LIBCODEC2_NUEVA IONSHIM_SO CARPETA_DE_LOG [RONDAS]
# Copia dos librerias a /data/local/tmp (se borran al terminar) y solo las cargan los procesos de esta prueba.
# No usa root, no monta nada ni reinicia servicios. Requiere permiso del usuario.
set -eu
lib=${1:?falta la libcodec2_vndk.so nueva}
shim=${2:?falta ionshim.so}
out=${3:?falta la carpeta de log}
rondas=${4:-10}
dest=/data/local/tmp/hy300_c2
mkdir -p "$out"
exec > >(tee "$out/prueba.log") 2>&1
paso() { echo "=== $(date +%T) $*"; }

[ "$(adb shell id -u | tr -d '\r')" = 2000 ] || { echo "adb esta como root: ejecuta adb unroot antes"; exit 1; }
paso "copiar las librerias"
adb shell mkdir $dest
trap 'adb shell rm -rf $dest' EXIT
adb push "$lib" $dest/libcodec2_vndk.so
adb push "$shim" $dest/ionshim.so
[ "$(adb shell sha256sum $dest/libcodec2_vndk.so | cut -d' ' -f1)" = "$(sha256sum "$lib" | cut -d' ' -f1)" ] || { echo "la copia no coincide"; exit 1; }

paso "muestra: reservas ION que pide la libreria nueva"
f=/system/product/media/audio/ui/KeypressStandard.ogg
adb shell "LD_LIBRARY_PATH=$dest LD_PRELOAD=$dest/ionshim.so timeout 15 stagefright -a $f 2>&1 | grep -E 'ionshim|total of'" > "$out/muestra_B.txt" || true
cat "$out/muestra_B.txt"
grep -q 'flags=1->1' "$out/muestra_B.txt" || { echo "la libreria nueva no pide memoria con cache: prueba detenida"; exit 1; }

paso "comparacion alternada, $rondas rondas de 7 sonidos, sin registro"
adb shell "D=$dest; R=$rondas; "'a=0; b=0; n=0; i=0
  bien() { echo "$1" | grep -q "total of [1-9][0-9]* bytes"; }
  while [ $i -lt $R ]; do
    for f in /system/product/media/audio/ui/*.ogg /system/product/media/audio/alarms/Alarm_Beep_02.ogg; do
      r=$(timeout 15 stagefright -a $f 2>&1); bien "$r" && a=$((a+1))
      r=$(LD_LIBRARY_PATH=$D timeout 15 stagefright -a $f 2>&1); bien "$r" && b=$((b+1))
      n=$((n+1))
    done
    i=$((i+1)); echo "ronda $i: A actual $a de $n | B parcheada $b de $n"
  done
  cat /sys/class/thermal/thermal_zone0/temp'
paso "fin: se borran las librerias del equipo"
