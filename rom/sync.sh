#!/bin/bash
# Dentro del contenedor: checkout superficial de AOSP 12.1 en /src. Se detiene si quedan menos de 50 GB libres.
set -e
TAG=android-12.1.0_r27
cd /src
[ -d .repo/manifests ] || repo init -u https://android.googlesource.com/platform/manifest -b "$TAG" \
    --depth=1 -g default,-darwin,-mips --no-clone-bundle < /dev/null
( while true; do
    libre=$(df --output=avail -BG /src | tail -1 | tr -dc 0-9)
    echo "[guardia] libre=${libre}G fuentes=$(du -sh /src 2>/dev/null | cut -f1) $(date +%H:%M)"
    if [ "$libre" -lt 50 ]; then echo "[guardia] menos de 50 GB libres: se detiene la sincronizacion"; pkill -f "repo sync" ; pkill git; exit 1; fi
    sleep 120
  done ) &
G=$!
repo sync -c -j6 --no-tags --no-clone-bundle --optimized-fetch --prune
kill $G
echo "[sync] COMPLETO"
df -h /src; du -sh /src /src/.repo
