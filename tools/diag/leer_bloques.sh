#!/bin/bash
# Lee los tres bloques de registros de pantalla de las lecturas anteriores (a12tv_registros2 y a11_arranque).
# Uso: leer_bloques.sh CARPETA_DE_LOG   (Android 12 TV: hace "adb root" y al final "adb unroot")
# Solo escribe la direccion a consultar en .../sunxi_dump/dump; nunca usa .../write ni .../compare.
set -u
out=${1:?falta la carpeta de log}
mkdir -p "$out"
adb root
timeout 30 adb wait-for-device
trap 'adb unroot' EXIT
{
    date '+%F %T'
    for r in 0x051c0000,0x051c01fc 0x05200000,0x052000fc 0x05280000,0x052800fc; do
        echo "--- $r"
        timeout 10 adb shell "echo $r > /sys/class/sunxi_dump/dump && cat /sys/class/sunxi_dump/dump" || { echo "FALLO en $r: paro aqui"; exit 1; }
    done
} | tee "$out/bloques_amplios.log"
[ "${PIPESTATUS[0]}" -eq 0 ] || exit 1
bash "$(dirname "$0")/leer_comparar.sh" "$out"
