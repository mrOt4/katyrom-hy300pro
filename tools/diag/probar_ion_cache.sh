#!/bin/bash
# Prueba (Android 12 TV): el cliente (stagefright, mediaserver, apps) reserva sin cache la memoria ION con la
# que envia los datos al decodificador por software. Hipotesis: por eso la cabecera de los .ogg llega vacia a
# veces. Se compara, alternando, el mismo comando con la memoria como hoy (A) y pidiendola con cache (B).
# Uso: probar_ion_cache.sh IONSHIM_SO CARPETA_DE_LOG [RONDAS]
# Copia una libreria a /data/local/tmp (se borra al terminar) y solo la cargan los procesos de esta prueba.
# No usa root, no monta nada ni reinicia servicios. Requiere permiso del usuario.
set -eu
shim=${1:?falta ionshim.so}
out=${2:?falta la carpeta de log}
rondas=${3:-10}
dest=/data/local/tmp/hy300_ionshim.so
mkdir -p "$out"
exec > >(tee "$out/prueba.log") 2>&1
paso() { echo "=== $(date +%T) $*"; }

[ "$(adb shell id -u | tr -d '\r')" = 2000 ] || { echo "adb esta como root: ejecuta adb unroot antes"; exit 1; }
paso "copiar la libreria"
adb push "$shim" $dest
trap 'adb shell rm -f $dest' EXIT
[ "$(adb shell sha256sum $dest | cut -d' ' -f1)" = "$(sha256sum "$shim" | cut -d' ' -f1)" ] || { echo "la copia no coincide"; exit 1; }

paso "muestra: reservas ION de una decodificacion A y otra B"
f=/system/product/media/audio/ui/KeypressStandard.ogg
adb shell "LD_PRELOAD=$dest timeout 15 stagefright -a $f 2>&1 | grep -E 'ionshim|total of'" > "$out/muestra_A.txt" || true
adb shell "HY300_ION_CACHED=1 LD_PRELOAD=$dest timeout 15 stagefright -a $f 2>&1 | grep -E 'ionshim|total of'" > "$out/muestra_B.txt" || true
echo "--- A"; cat "$out/muestra_A.txt"
echo "--- B"; cat "$out/muestra_B.txt"
grep -q '^ionshim:' "$out/muestra_A.txt" || { echo "la libreria no registro ninguna reserva: prueba no valida"; exit 1; }

paso "comparacion alternada, $rondas rondas de 7 sonidos"
adb shell "S=$dest; R=$rondas; "'a=0; b=0; n=0; i=0
  bien() { echo "$1" | grep -q "total of [1-9][0-9]* bytes"; }
  while [ $i -lt $R ]; do
    for f in /system/product/media/audio/ui/*.ogg /system/product/media/audio/alarms/Alarm_Beep_02.ogg; do
      r=$(LD_PRELOAD=$S timeout 15 stagefright -a $f 2>&1); bien "$r" && a=$((a+1))
      r=$(HY300_ION_CACHED=1 LD_PRELOAD=$S timeout 15 stagefright -a $f 2>&1); bien "$r" && b=$((b+1))
      n=$((n+1))
    done
    i=$((i+1)); echo "ronda $i: A sin cache $a de $n | B con cache $b de $n"
  done
  cat /sys/class/thermal/thermal_zone0/temp'
paso "fin: se borra la libreria del equipo"
