#!/bin/bash
# Prueba (Android 12 TV) de la causa de que no suene el altavoz: el HAL arranca con
# vendor.audio.output.active=AUDIO_CODEC y Android 11 le mandaba audio_devices_out_active=AUDIO_SPEAKER.
# Reproduce tres avisos distintos (1, 2 y 3 pitidos):
#   1 pitido:   tal como esta ahora
#   2 pitidos:  tras mandar audio_devices_out_active=AUDIO_SPEAKER
#   3 pitidos:  ademas con speaker_volume subido (despues vuelve al valor de antes)
# Uso: probar_altavoz.sh CARPETA_DE_LOG
# Usa adb root para leer el mezclador y lo quita al terminar. No monta ni reinicia servicios. Copia tres
# WAV a /data/local/tmp (se borran). La salida elegida queda en AUDIO_SPEAKER. Requiere permiso del usuario.
set -eu
out=${1:?falta la carpeta de log}
vol=${VOL_PRUEBA:-25}
dest=/data/local/tmp/hy300_altavoz
mkdir -p "$out"
exec > >(tee "$out/prueba.log") 2>&1
paso() { echo "=== $(date +%T) $*"; }
# Llamadas binder a AudioFlinger: 21 = setParameters, 22 = getParameters (solo lectura)
leer() { adb shell "service call media.audio_flinger 22 i32 0 s16 $1" | sed -n "s/.*'\(.*\)')*$/\1/p" | tr -d "\n. " ; echo; }
poner() { adb shell "service call media.audio_flinger 21 i32 0 s16 '$1'"; }

[ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] || { echo "el equipo no ha terminado de arrancar"; exit 1; }
paso "generar los avisos"
tmp=$(mktemp -d)
for n in 1 2 3; do
    # n pitidos de 700 Hz: 0,6 s de tono y 0,4 s de silencio cada uno, a media amplitud
    ffmpeg -v error -f lavfi -i "aevalsrc=0.5*sin(2*PI*700*t)*lt(mod(t\,1)\,0.6):s=48000:d=$n" -ac 2 "$tmp/pitidos$n.wav"
done

paso "root temporal y copia"
adb root
adb wait-for-device
volumen_antes=
terminar() {
    [ -n "$volumen_antes" ] && poner "speaker_volume=$volumen_antes" >/dev/null || true
    adb shell rm -rf $dest || true
    rm -rf "$tmp"
    adb unroot || true
}
trap terminar EXIT
adb shell mkdir -p $dest
adb push "$tmp"/pitidos*.wav $dest/

estado() {
    adb shell 'echo "salida activa: $(getprop vendor.audio.output.active)"; for c in 0 4; do echo "== mezclador $c"; tinymix -D $c 2>&1; done' > "$out/estado_$1.txt"
    grep -E 'salida activa|DAC Src|Speaker|Headphone' "$out/estado_$1.txt" || true
}
sonar() {
    paso "SONIDO $1: $1 pitido(s)"
    adb shell "stagefright -a -o $dest/pitidos$1.wav > $dest/sf$1.txt 2>&1 & p=\$!; sleep 1.5
        for f in /proc/asound/card*/pcm*p/sub0/status; do s=\$(head -1 \$f); [ \"\$s\" = closed ] || echo \"\$f \$s\"; done
        wait \$p; echo stagefright rc=\$?; cat $dest/sf$1.txt"
    adb shell dumpsys media.audio_flinger | grep -m1 'Frames written'
    sleep 4
}

desde=$(adb shell "date '+%m-%d %H:%M:%S.000'" | tr -d '\r')
paso "estado inicial"
estado 0
for k in audio_devices_out_active speaker_volume headphone_volume; do echo "parametro: $(leer $k)"; done
volumen_antes=$(leer speaker_volume | grep -o '[0-9]*' | head -1)
[ -n "$volumen_antes" ] || { echo "no puedo leer speaker_volume: prueba detenida"; exit 1; }
sonar 1
estado 1

paso "mandar audio_devices_out_active=AUDIO_SPEAKER"
poner audio_devices_out_active=AUDIO_SPEAKER
sleep 2
estado 1b
sonar 2
estado 2

paso "speaker_volume $volumen_antes -> $vol"
poner "speaker_volume=$vol"
sleep 1
sonar 3
estado 3
paso "volver a speaker_volume=$volumen_antes"
poner "speaker_volume=$volumen_antes"

adb logcat -d -v threadtime -T "$desde" | grep -E 'audio_hw|audio_route|HAL\.SOUND|THAL|AudioFlinger|AudioPlayer' > "$out/logcat_audio.txt" || true
echo "temperatura: $(adb shell cat /sys/class/thermal/thermal_zone0/temp)"
paso "fin"
