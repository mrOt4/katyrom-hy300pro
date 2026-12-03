#!/usr/bin/env bash
# Busca referencias a unos patrones en APKs, jars y ficheros extraidos de las imagenes (solo lectura).
# Uso: scripts/find_refs.sh <dir_super_parts> <dir_extraccion_nueva> <dir_apks> <salida.txt> <regex>
set -u
SP="${1:?}"; X="${2:?}"; APKS="${3:?}"; OUT="${4:?}"; PAT="${5:?}"

mkdir -p "$X"
# Extraer (rdump no modifica la imagen) framework, etc, bin y lib de configuracion.
for spec in "system_a:/system/framework" "system_a:/system/etc" "system_a:/system/bin" \
            "vendor_a:/etc" "vendor_a:/bin" "product_a:/etc" "product_a:/overlay"; do
    img="${spec%%:*}"; dir="${spec##*:}"
    d="$X/${img%_a}"; mkdir -p "$d"
    debugfs -R "rdump $dir $d" "$SP/$img.img" 2>/dev/null
done

: > "$OUT"
{
echo "## patron: $PAT"
echo
echo "## 1) ficheros no comprimidos (rc, xml, jar/odex/vdex en bruto, binarios)"
rg -a -l -e "$PAT" "$X" 2>/dev/null | sed "s#$X/##" | sort
echo
echo "## 2) dentro de APK/JAR (classes*.dex descomprimidos)"
find "$APKS" "$X" \( -name '*.apk' -o -name '*.jar' \) -type f | sort | while read -r f; do
    hits="$(unzip -p "$f" 'classes*.dex' 2>/dev/null | rg -a -o -e "$PAT" | sort | uniq -c | tr '\n' ' ')"
    [ -n "$hits" ] && echo "${f#*/firmware/}: $hits"
done
echo
echo "## 3) manifiestos (aapt xmltree) que nombran el patron"
find "$APKS" -name '*.apk' -type f | sort | while read -r f; do
    if /usr/bin/aapt dump xmltree "$f" AndroidManifest.xml 2>/dev/null | rg -q -e "$PAT"; then
        echo "${f#*/firmware/}"
    fi
done
} >> "$OUT" 2>&1
echo "listo -> $OUT ($(wc -l < "$OUT") lineas)"
