#!/bin/bash
# Prueba (Android 12 TV) del gobernador schedutil: reposo con el gobernador actual, reposo con schedutil y video
# H.264 1080p30 en bucle sin sonido con schedutil, anotando temperaturas, frecuencia y contador del ventilador.
# Usa adb root solo para cambiar y devolver scaling_governor (cambio en memoria, se pierde al reiniciar). Copia el
# video y el reproductor a /data/local/tmp y los borra al terminar. Corta si pasa de 80 C o si el contador del
# ventilador cae. Requiere permiso del usuario.
# Con el modo "control" no usa adb root ni toca el gobernador: reposo y video tal como esta el equipo.
# Uso (desde la raiz del proyecto): probar_gobernador.sh CARPETA_DE_LOG [seg_reposo] [seg_video] [schedutil|control]
set -eu
out=${1:?falta la carpeta de log}
reposo=${2:-180}
duracion=${3:-1200}
modo=${4:-schedutil}
case "$modo" in schedutil|control) ;; *) echo "modo desconocido: $modo"; exit 1 ;; esac
export ANDROID_SERIAL=<SERIAL>
aqui=$(cd "$(dirname "$0")" && pwd)
jar=aosp12/prebuilts/sdk/31/public/android.jar
dest=/data/local/tmp/hy300_video
gov=/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor
tis=/sys/devices/system/cpu/cpu0/cpufreq/stats/time_in_state
LIMITE=80000   # milesimas de grado
VENT_MIN=100   # pulsos por segundo (ahora unos 200; el Android 11 de fabrica avisaba por debajo de unos 47)
mkdir -p "$out"
exec > >(tee "$out/prueba.log") 2>&1
paso() { echo "=== $(date +%T) $*"; }

[ "$(adb shell getprop ro.product.model | tr -d '\r')" = "HY300 Pro" ] || { echo "modelo inesperado"; exit 1; }
[ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] || { echo "el equipo no ha terminado de arrancar"; exit 1; }

original=
cambiado=0
rep=
tmp=$(mktemp -d)
como_root() { adb root >/dev/null; sleep 3; adb wait-for-device; [ "$(adb shell id -u | tr -d '\r')" = 0 ]; }
sin_root() { adb unroot >/dev/null || true; sleep 3; adb wait-for-device; echo "adb uid $(adb shell id -u | tr -d '\r')"; }
parar_video() {
    [ -n "$rep" ] || return 0
    adb shell pkill -f ReproducirVideo >/dev/null 2>&1 || true
    wait "$rep" 2>/dev/null || true
    rep=
}
restaurar() {
    [ $cambiado = 1 ] || return 0
    paso "devolver el gobernador a $original"
    if como_root; then
        echo "gobernador antes de devolverlo: $(adb shell cat $gov | tr -d '\r')"
        adb shell "echo $original > $gov"
        echo "gobernador ahora: $(adb shell cat $gov | tr -d '\r')"
        cambiado=0
    else
        echo "NO SE PUDO DEVOLVER: reiniciar el proyector lo deja como estaba"
    fi
    sin_root
}
terminar() {
    set +e
    parar_video
    restaurar
    adb shell rm -rf $dest
    rm -rf "$tmp"
    paso "limpieza hecha; /data/local/tmp: $(adb shell ls /data/local/tmp | tr -d '\r' | tr '\n' ' ')(fin)"
}
trap terminar EXIT

paso "preparar video sin sonido y reproductor (en el PC)"
ffmpeg -v error -f lavfi -i testsrc2=s=1920x1080:r=30:d=60 \
    -c:v libx264 -profile:v high -level 4.1 -pix_fmt yuv420p -b:v 8M -maxrate 10M -bufsize 16M \
    -movflags +faststart "$tmp/prueba.mp4"
javac --release 8 -Xlint:-options -cp "$jar" -d "$tmp/clases" "$aqui/video/ReproducirVideo.java"
d8 --min-api 31 --lib "$jar" --output "$tmp/rep.jar" "$tmp"/clases/*.class
adb shell mkdir -p $dest
adb push "$tmp/prueba.mp4" "$tmp/rep.jar" $dest/

echo "fase hora cpu_mC gpu_mC khz ventilador uptime_s enfria_cpu enfria_2" > "$out/muestras.txt"
ant_v= ; ant_t= ; bajos=0 ; fallos=0 ; n=0
# muestrea FASE SEGUNDOS: una linea cada 10 s; devuelve 1 si hay que cortar
muestrea() {
    local fase=$1 fin=$(( $(date +%s) + $2 )) l h c g f v t e1 e2 ritmo
    ant_v= ; ant_t=
    while [ "$(date +%s)" -lt $fin ]; do
        l=$(timeout 8 adb shell 'cd /sys/class/thermal; echo $(date +%T) $(cat thermal_zone0/temp) $(cat thermal_zone1/temp) $(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq) $(cat /sys/devices/platform/fan_ctrl/debug_fantrl) $(cut -d" " -f1 /proc/uptime) $(cat cooling_device0/cur_state) $(cat cooling_device1/cur_state)' | tr -d '\r') || l=
        read -r h c g f v t e1 e2 <<< "$l" || true
        if [ -z "${e2:-}" ]; then
            fallos=$((fallos + 1)); echo "lectura fallida ($fallos)"
            [ $fallos -lt 3 ] || { paso "CORTE: no se puede leer el equipo"; return 1; }
            sleep 5; continue
        fi
        fallos=0
        echo "$fase $l" >> "$out/muestras.txt"
        ritmo=-
        if [ -n "$ant_v" ]; then
            ritmo=$(awk -v a="$ant_v" -v b="$v" -v x="$ant_t" -v y="$t" 'BEGIN{printf "%d", (b-a)/(y-x)}')
            if [ "$ritmo" -lt $VENT_MIN ]; then bajos=$((bajos + 1)); else bajos=0; fi
        fi
        ant_v=$v ; ant_t=$t
        n=$((n + 1))
        if [ $((n % 6)) = 1 ]; then
            echo "$fase $h cpu $((c / 1000)) C gpu $((g / 1000)) C $((f / 1000)) MHz ventilador $ritmo/s enfriamiento $e1/$e2"
        fi
        if [ "$c" -ge $LIMITE ] || [ "$g" -ge $LIMITE ]; then paso "CORTE: temperatura cpu=$c gpu=$g"; return 1; fi
        if [ $bajos -ge 2 ]; then paso "CORTE: ventilador a $ritmo/s"; return 1; fi
        # una pulsacion neutra (Mayusculas) cada 4 minutos para que no salte el salvapantallas
        if [ $((n % 24)) = 0 ]; then adb shell input keyevent 59 || true; fi
        sleep 9
    done
}
estados() { adb shell "cat $tis; echo total_trans \$(cat ${tis%/*}/total_trans)" | tr -d '\r' > "$out/tis_$1.txt"; }

paso "fase 1: reposo $reposo s con el gobernador actual"
estados 0
muestrea reposo_actual "$reposo"
estados 1

if [ "$modo" = schedutil ]; then
paso "cambiar el gobernador"
como_root || { echo "sin root: no se cambia nada"; exit 1; }
original=$(adb shell cat $gov | tr -d '\r')
echo "gobernador original: $original"
case "$original" in performance|schedutil|ondemand|conservative|powersave|userspace) ;; *) echo "valor inesperado"; sin_root; exit 1 ;; esac
adb shell 'grep -iE "gpu|mali|pll_cpu| ve" /sys/kernel/debug/clk/clk_summary' > "$out/relojes.txt" 2>&1 || echo "sin lectura de relojes"
cambiado=1
adb shell "echo schedutil > $gov"
nuevo=$(adb shell cat $gov | tr -d '\r')
echo "gobernador ahora: $nuevo"
sin_root
[ "$nuevo" = schedutil ] || { echo "no se aplico"; exit 1; }

paso "fase 2: reposo $reposo s con schedutil"
estados 2
muestrea reposo_schedutil "$reposo"
fi
estados 3

paso "video 1080p30 en bucle $duracion s sin sonido, modo $modo"
desde=$(adb shell "date '+%m-%d %H:%M:%S.000'" | tr -d '\r')
tam=$(adb shell wm size | grep -o '[0-9]*x[0-9]*' | tail -1)
adb shell "CLASSPATH=$dest/rep.jar timeout $((duracion + 40)) app_process /system/bin ReproducirVideo $dest/prueba.mp4 ${tam%x*} ${tam#*x} $duracion" \
    > "$out/reproductor.log" 2>&1 &
rep=$!
muestrea video 60
timeout 10 adb exec-out screencap -p > "$out/captura.png" || echo "sin captura"
timeout 10 adb shell 'top -b -n 1 -m 8' > "$out/top.txt" || echo "sin top"
muestrea video $((duracion - 75))
estados 4
rc=0; wait $rep || rc=$?
rep=
paso "reproductor rc=$rc"
grep -E 'metrica|ERROR|fin' "$out/reproductor.log" | grep -iE 'frames|durationMs|playingMs|ERROR|fin' || true
adb logcat -d -T "$desde" > "$out/logcat.txt"
timeout 10 adb shell dumpsys power | grep -m1 'mWakefulness=' || true
paso "fin de las fases"
