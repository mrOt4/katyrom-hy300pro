#!/bin/bash
# Prueba en memoria (Android 12 TV): escritorio en YUV 0x201, como Android 11, para que hwcomposer lo
# mande por el plano de video.
# Uso: probar_yuv.sh BINARIO_SURFACEFLINGER CARPETA_DE_LOG [BUFERES]
# BUFERES (3-6, por defecto 6) fija ro.surface_flinger.max_frame_buffer_acquired_buffers hasta el siguiente reinicio
# (Android 12 TV usa 2 por defecto, Android 11 usa 6).
# No escribe en la eMMC: el binario va a un tmpfs, se monta encima de /system/bin/surfaceflinger y las
# propiedades no son persistentes. Reiniciar el proyector (o desenchufarlo) lo deshace todo.
# Reinicia surfaceflinger y con el la interfaz de Android. Requiere permiso del usuario.
set -eu
bin=${1:?falta el binario}
out=${2:?falta la carpeta de log}
buf=${3:-6}
prop=ro.surface_flinger.max_frame_buffer_acquired_buffers
case "$buf" in [3-6]) ;; *) echo "BUFERES debe ser de 3 a 6"; exit 1 ;; esac
dest=/mnt/hy300sf
sf=/system/bin/surfaceflinger
mkdir -p "$out"
exec > >(tee "$out/prueba.log") 2>&1
paso() { echo "=== $(date +%T) $*"; }
suma() { timeout 20 adb shell sha256sum "$1" | cut -d' ' -f1; }

paso "adb root"
adb root
timeout 30 adb wait-for-device
paso "estado previo"
adb shell "ls -lZ $sf; getprop debug.hy300.fb_format; pidof surfaceflinger"
if adb shell mount | grep -q " $sf "; then echo "ya hay un montaje sobre $sf: reinicia antes"; exit 1; fi
paso "copiar a tmpfs y montar"
adb shell "mkdir -p $dest && mount -t tmpfs -o size=16m,mode=755 tmpfs $dest"
adb push "$bin" "$dest/surfaceflinger"
adb shell "chown root:shell $dest/surfaceflinger && chmod 755 $dest/surfaceflinger && chcon u:object_r:surfaceflinger_exec:s0 $dest/surfaceflinger"
local_sum=$(sha256sum "$bin" | cut -d' ' -f1)
[ "$(suma $dest/surfaceflinger)" = "$local_sum" ] || { echo "la copia no coincide"; exit 1; }
adb shell "mount --bind $dest/surfaceflinger $sf"
[ "$(suma $sf)" = "$local_sum" ] || { echo "el montaje no coincide"; exit 1; }
paso "usar $buf bufferes de pantalla"
adb shell "setprop $prop $buf"
[ "$(adb shell getprop $prop)" = "$buf" ] || { echo "la propiedad no quedo en $buf (reinicia antes)"; exit 1; }
paso "activar YUV y reiniciar surfaceflinger"
adb logcat -c || true
adb shell "setprop debug.hy300.fb_format 513 && setprop ctl.restart surfaceflinger"
listo=
for _ in $(seq 60); do
    sleep 3
    if timeout 10 adb shell dumpsys SurfaceFlinger 2>/dev/null | grep -q FramebufferSurface; then listo=1; break; fi
done
[ -n "$listo" ] || echo "AVISO: surfaceflinger no responde"
sleep 20
paso "comprobaciones"
pid=$(adb shell pidof surfaceflinger || true)
echo "pid surfaceflinger: $pid"
[ -n "$pid" ] && echo "binario en marcha: $(suma /proc/$pid/exe) (esperado $local_sum)"
timeout 30 adb shell dumpsys SurfaceFlinger > "$out/dumpsys_sf.txt" 2>&1 || true
grep -E 'NUM_FRAMEBUFFER_SURFACE_BUFFERS|FramebufferSurface|ANativeWindow|ARGB8888' "$out/dumpsys_sf.txt" | cut -c1-220 || true
timeout 30 adb logcat -d > "$out/logcat.txt" 2>&1 || true
timeout 30 adb shell dmesg > "$out/dmesg.txt" 2>&1 || true
grep -E 'Fatal signal|FATAL EXCEPTION|videotunnel|DecoderDisplay|unsupport|signal changed|HY300 YUV' "$out/logcat.txt" | head -30 || true
paso "fin: adb unroot. Para deshacer todo: adb reboot"
adb unroot || true
