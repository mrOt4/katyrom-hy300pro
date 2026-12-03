#!/bin/bash
# Apaga y enciende la pantalla de Android 12 TV (reinicia decd, chip MIPS y ge2d) con un wake_lock para que
# el equipo no duerma. No escribe en la eMMC. Requiere permiso del usuario.
# Uso: ciclo_pantalla.sh CARPETA_DE_LOG
set -u
out=${1:?falta la carpeta de log}
mkdir -p "$out"
{
    date '+%F %T'
    adb root; timeout 30 adb wait-for-device
    timeout 20 adb shell 'echo hy300diag > /sys/power/wake_lock && logcat -c' || { echo "sin wake_lock: no apago"; adb unroot; exit 1; }
    echo "apagar $(date +%T)"; timeout 20 adb shell input keyevent 223
    sleep 12
    echo "encender $(date +%T)"; timeout 20 adb shell input keyevent 224
    sleep 30
    echo "comprobar $(date +%T)"
    timeout 20 adb shell 'pidof surfaceflinger system_server tvserver; dumpsys power | grep -m1 mWakefulness=; cat /sys/power/wake_lock'
} 2>&1 | tee "$out/ciclo.log"
timeout 30 adb shell dumpsys SurfaceFlinger > "$out/dumpsys_sf.txt" 2>&1
timeout 30 adb logcat -d > "$out/logcat.txt" 2>&1
timeout 30 adb shell dmesg > "$out/dmesg.txt" 2>&1
{
    timeout 20 adb shell 'echo hy300diag > /sys/power/wake_unlock'
    adb unroot
} 2>&1 | tee -a "$out/ciclo.log"
grep -E 'runtimeSuspend|runtimeResume|Screen OFF|Screen ON|remap framebuffer|mips start|waitForCommitFinish|Fatal signal|signal changed' "$out/logcat.txt" | cut -c1-170
grep -E 'not mapped|invalid address' "$out/dmesg.txt"
