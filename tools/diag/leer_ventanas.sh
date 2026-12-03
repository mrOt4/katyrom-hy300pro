#!/bin/bash
# Lee registros de la salida de panel con sunxi_dump (necesita "adb root" antes).
# Solo escribe la direccion a consultar en .../dump; nunca usa .../write ni .../compare.
set -u
leer() {
    printf "%s %-34s " "$1" "$2"
    timeout 10 adb shell "echo $1 > /sys/class/sunxi_dump/dump && cat /sys/class/sunxi_dump/dump" || { echo "FALLO: paro aqui"; exit 1; }
}
leer 0x051c0180 "ventana de imagen (video)"
leer 0x051c01a8 "ventana de la interfaz (RGB)"
leer 0x0528008c "origen X de la capa"
leer 0x0520000c "ventana video (firmware)"
leer 0x051c0174 "contador de cuadros (1)"
leer 0x051c0174 "contador de cuadros (2)"
for a in 0x051c0010 0x051c0014 0x051c001c 0x051c0024 0x051c0028 0x051c0168 0x051c016c; do leer $a "panel, referencia"; done
