#!/bin/bash
# Lee los mismos registros de pantalla en Android 11 y en Android 12 TV, mas el estado grafico.
# Uso: leer_comparar.sh CARPETA_DE_LOG
# Necesita acceso a sunxi_dump: "adb root" en Android 12 TV; en Android 11 el parche a11_regs_parche.py.
# Solo escribe la direccion a consultar en .../dump; nunca usa .../write ni .../compare.
# getprop, logcat y dmesg llevan datos privados del equipo: no compartirlos.
set -u
out=${1:?falta la carpeta de log}
mkdir -p "$out"
leer() { timeout 10 adb shell "echo $1 > /sys/class/sunxi_dump/dump && cat /sys/class/sunxi_dump/dump"; }
{
    date '+%F %T'
    for r in 0x051c0180 0x051c01a8 0x0528008c; do
        v=$(leer $r) || { echo "FALLO en $r: paro aqui"; exit 1; }
        echo "$r $v"
    done
    for r in 0x051c0170,0x051c01bc 0x05280080,0x052800bc 0x05200000,0x0520003c; do
        echo "--- $r"; leer $r || { echo "FALLO en $r: paro aqui"; exit 1; }
    done
    for r in 0x051c0010 0x051c0014 0x051c001c 0x051c0024 0x051c0028 0x051c0168 0x051c016c; do
        echo "$r $(leer $r)"
    done
} | tee "$out/ventanas.log"
[ "${PIPESTATUS[0]}" -eq 0 ] || exit 1
timeout 30 adb shell dumpsys SurfaceFlinger > "$out/dumpsys_sf.txt" 2>&1
timeout 30 adb logcat -d > "$out/logcat.txt" 2>&1
timeout 30 adb shell getprop > "$out/getprop.txt" 2>&1
timeout 30 adb shell dmesg > "$out/dmesg.txt" 2>&1
wc -l "$out"/*.txt
