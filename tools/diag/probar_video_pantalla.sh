#!/bin/bash
# Prueba (Android 12 TV) de video en pantalla: genera en el PC un H.264 1080p30 de 30 s con sonido (un destello
# y un pitido cada segundo), lo reproduce a pantalla completa con tools/diag/video/ReproducirVideo.java y lee
# registros, metricas del reproductor, temperatura y una captura. Sin root, sin instalar nada ni cambiar ajustes.
# Copia el video y el reproductor a /data/local/tmp y los borra al terminar. Requiere permiso del usuario.
# Uso (desde la raiz del proyecto): probar_video_pantalla.sh CARPETA_DE_LOG
set -eu
out=${1:?falta la carpeta de log}
aqui=$(cd "$(dirname "$0")" && pwd)
jar=aosp12/prebuilts/sdk/31/public/android.jar
dest=/data/local/tmp/hy300_video
mkdir -p "$out"
exec > >(tee "$out/prueba.log") 2>&1
paso() { echo "=== $(date +%T) $*"; }
oculta() { sed -E 's/([0-9A-Fa-f]{2}[:_]){5}[0-9A-Fa-f]{2}/MAC/g'; }
temp() { adb shell 'cat /sys/class/thermal/thermal_zone*/temp' | tr -d '\r' | tr '\n' ' '; echo; }

[ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] || { echo "el equipo no ha terminado de arrancar"; exit 1; }
tmp=$(mktemp -d)
video=$tmp/prueba.mp4
paso "generar el video (en el PC)"
ffmpeg -v error -f lavfi -i testsrc2=s=1920x1080:r=30:d=30 \
    -f lavfi -i "aevalsrc=0.02*sin(2*PI*220*t)+0.15*sin(2*PI*(440+220*mod(floor(t)\,3))*t)*lt(mod(t\,1)\,0.15):s=48000:d=30" \
    -vf "drawbox=x=iw-360:y=60:w=300:h=300:color=white:t=fill:enable='lt(mod(t,1),0.15)'" \
    -c:v libx264 -profile:v high -level 4.1 -pix_fmt yuv420p -b:v 8M -maxrate 10M -bufsize 16M \
    -c:a aac -b:a 128k -ac 2 -shortest -movflags +faststart "$video"
paso "compilar el reproductor (en el PC)"
javac --release 8 -Xlint:-options -cp "$jar" -d "$tmp/clases" "$aqui/video/ReproducirVideo.java"
d8 --min-api 31 --lib "$jar" --output "$tmp/rep.jar" "$tmp"/clases/*.class
terminar() {
    adb shell rm -rf $dest || true
    rm -rf "$tmp"
}
trap terminar EXIT
adb shell mkdir -p $dest
adb push "$video" "$tmp/rep.jar" $dest/
paso "temperaturas antes: $(temp)"
bt=$(adb shell dumpsys bluetooth_manager | grep -c 'ConnectionState: STATE_CONNECTED' || true)
echo "cascos bluetooth conectados: $bt"
tam=$(adb shell wm size | grep -o '[0-9]*x[0-9]*' | tail -1)

desde=$(adb shell "date '+%m-%d %H:%M:%S.000'" | tr -d '\r')
paso "reproducir a pantalla completa ($tam)"
adb shell "CLASSPATH=$dest/rep.jar timeout 70 app_process /system/bin ReproducirVideo $dest/prueba.mp4 ${tam%x*} ${tam#*x}" \
    > "$out/reproductor.log" 2>&1 &
rep=$!
sleep 9
paso "lectura a mitad: temperaturas $(temp)"
timeout 10 adb exec-out screencap -p > "$out/captura.png" || echo "sin captura"
timeout 10 adb shell 'top -b -n 1 -m 8' > "$out/top.txt" || echo "sin top"
timeout 10 adb shell dumpsys SurfaceFlinger > "$out/surfaceflinger.txt" || echo "SurfaceFlinger no respondio"
timeout 10 adb shell dumpsys media.audio_flinger > "$out/audioflinger.txt" || echo "AudioFlinger no respondio"
awk '/^Output thread/{p=1} /^ *[0-9]+ Effect Chains/{p=0} p' "$out/audioflinger.txt" |
    grep -E '^Output thread|Standby:|Output devices' | oculta || true
rc=0; wait $rep || rc=$?
paso "reproductor rc=$rc; temperaturas despues: $(temp)"
oculta < "$out/reproductor.log"
adb logcat -d -T "$desde" > "$out/logcat.txt"
paso "fin"
