#!/bin/bash
# Prueba (Android 12 TV) de sonido largo por la salida que este activa (Bluetooth si hay cascos conectados).
# Reproduce 15 s de pitidos de 700 Hz en tres tramos de 5 s, de flojo a mas fuerte, y mientras tanto lee
# AudioFlinger y Bluetooth. Sin root, sin setprop ni cambios de volumen. Copia un WAV a /data/local/tmp
# y lo borra al terminar. Requiere permiso del usuario.
# Uso: probar_cascos.sh CARPETA_DE_LOG
set -eu
out=${1:?falta la carpeta de log}
dest=/data/local/tmp/hy300_cascos
mkdir -p "$out"
exec > >(tee "$out/prueba.log") 2>&1
paso() { echo "=== $(date +%T) $*"; }
oculta() { sed -E 's/([0-9A-Fa-f]{2}[:_]){5}[0-9A-Fa-f]{2}/MAC/g'; }

[ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] || { echo "el equipo no ha terminado de arrancar"; exit 1; }
paso "generar el aviso"
tmp=$(mktemp -d)
# 0,6 s de tono y 0,4 s de silencio; amplitud 0,03 / 0,1 / 0,25 cada 5 s
ffmpeg -v error -f lavfi -i "aevalsrc=if(lt(t\,5)\,0.03\,if(lt(t\,10)\,0.1\,0.25))*sin(2*PI*700*t)*lt(mod(t\,1)\,0.6):s=44100:d=15" -ac 2 "$tmp/tono.wav"
terminar() {
    adb shell rm -rf $dest || true
    rm -rf "$tmp"
}
trap terminar EXIT
adb shell mkdir -p $dest
adb push "$tmp/tono.wav" $dest/

desde=$(adb shell "date '+%m-%d %H:%M:%S.000'" | tr -d '\r')
paso "reproducir"
adb shell "stagefright -a -o $dest/tono.wav" > "$out/stagefright.log" 2>&1 &
sf=$!
for s in 3 8 13; do
    sleep $([ $s = 3 ] && echo 3 || echo 5)
    paso "lectura hacia el segundo $s"
    adb shell dumpsys media.audio_flinger > "$out/af_$s.txt"
    adb shell dumpsys media.audio_policy > "$out/ap_$s.txt"
    adb shell dumpsys bluetooth_manager > "$out/bt_$s.txt"
    awk '/^Output thread/{p=1} /^ *[0-9]+ Effect Chains/{p=0} p' "$out/af_$s.txt" |
        grep -E '^Output thread|Standby:|Output devices|Frames written|Total writes' | oculta || true
    grep -m1 -E 'mIsPlaying' "$out/bt_$s.txt" || true
done
rc=0; wait $sf || rc=$?
paso "stagefright rc=$rc"
cat "$out/stagefright.log"
adb logcat -d -T "$desde" > "$out/logcat.txt"
paso "fin"
