#!/usr/bin/env bash
# Inventario de APKs de system_a/product_a: paquete, version, sharedUserId, permisos.
# Uso: scripts/apk_inventory.sh <dir_super_parts> <dir_salida_apks> <csv_salida>
set -u
SP="${1:?dir con system_a.img product_a.img}"
OUT="${2:?dir de salida (nuevo)}"
CSV="${3:?csv de salida}"
AAPT=/usr/bin/aapt

mkdir -p "$OUT"
# rdump copia de la imagen ext4 al disco local; la imagen no se modifica (debugfs sin -w).
for spec in "system_a:/system/app" "system_a:/system/priv-app" "product_a:/app" "product_a:/priv-app"; do
    img="${spec%%:*}"; dir="${spec##*:}"
    dest="$OUT/${img%_a}$(dirname "$dir" | sed 's#/$##')"
    case "$img:$dir" in
        system_a:*) dest="$OUT/system${dir}";;
        product_a:*) dest="$OUT/product${dir}";;
    esac
    mkdir -p "$(dirname "$dest")"
    debugfs -R "rdump $dir $(dirname "$dest")" "$SP/$img.img" 2>/dev/null
done

echo "ubicacion|carpeta|paquete|versionName|sharedUserId|persistent|n_permisos|permisos_sensibles" > "$CSV"
find "$OUT" -name '*.apk' -type f | sort | while read -r apk; do
    info="$("$AAPT" dump badging "$apk" 2>/dev/null)"
    [ -z "$info" ] && { echo "${apk#$OUT/}|?|(aapt fallo)|||||" >> "$CSV"; continue; }
    pkg="$(echo "$info" | sed -n "s/^package: name='\([^']*\)'.*/\1/p" | head -1)"
    ver="$(echo "$info" | sed -n "s/.*versionName='\([^']*\)'.*/\1/p" | head -1)"
    suid="$(echo "$info" | sed -n "s/.*sharedUserId='\([^']*\)'.*/\1/p" | head -1)"
    pers="$(echo "$info" | rg -c 'persistent' || true)"
    perms="$(echo "$info" | sed -n "s/^uses-permission: name='\([^']*\)'.*/\1/p")"
    n="$(echo "$perms" | rg -c . || true)"
    sens="$(echo "$perms" | rg 'INSTALL_PACKAGES|DELETE_PACKAGES|READ_SMS|SEND_SMS|READ_CONTACTS|RECORD_AUDIO|CAMERA|ACCESS_FINE_LOCATION|READ_PHONE_STATE|GET_ACCOUNTS|SYSTEM_ALERT_WINDOW|REQUEST_INSTALL_PACKAGES|WRITE_SECURE_SETTINGS|MOUNT_UNMOUNT|REBOOT|RECEIVE_BOOT_COMPLETED|READ_LOGS|PACKAGE_USAGE_STATS|BIND_ACCESSIBILITY' | sed 's/android.permission.//' | tr '\n' ',' )"
    rel="${apk#$OUT/}"
    echo "$(dirname "$rel" | cut -d/ -f1-2)|$(basename "$(dirname "$rel")")|$pkg|$ver|$suid|${pers:-0}|${n:-0}|$sens" >> "$CSV"
done
echo "hecho: $(($(wc -l < "$CSV") - 1)) APKs -> $CSV"
