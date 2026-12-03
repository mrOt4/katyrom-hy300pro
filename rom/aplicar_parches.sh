#!/bin/bash
# Uso: aplicar_parches.sh DIR_FUENTES PARCHE...
# Aplica los parches en orden sobre DIR_FUENTES. Los parches se apoyan unos en otros, asi que
# primero busca cuantos de la serie ya estan puestos (quitandolos en orden inverso sobre una copia)
# y aplica solo los que faltan. Sale con 1 si alguno no aplica.
dir=$1
shift
parches=("$@")
n=${#parches[@]}
copia=$(mktemp -d) || exit 1
trap 'rm -rf "$copia"' EXIT

mapfile -t ficheros < <(sed -n 's|^+++ b/\([^[:space:]]*\).*|\1|p' "${parches[@]}" | sort -u)

puestos=0
for ((k = n; k > 0; k--)); do
    rm -rf "${copia:?}/arbol"
    mkdir -p "$copia/arbol"
    for f in "${ficheros[@]}"; do
        [ -f "$dir/$f" ] || continue
        mkdir -p "$copia/arbol/$(dirname "$f")"
        cp "$dir/$f" "$copia/arbol/$f"
    done
    ok=1
    for ((i = k - 1; i >= 0; i--)); do
        patch -d "$copia/arbol" -p1 -R -f -s -F0 --no-backup-if-mismatch < "${parches[i]}" >/dev/null 2>&1 ||
            { ok=0; break; }
    done
    [ $ok = 1 ] && { puestos=$k; break; }
done

for ((i = 0; i < n; i++)); do
    p=${parches[i]}
    [ $i -lt $puestos ] && { echo "ya aplicado: $p"; continue; }
    patch -d "$dir" -p1 -f -F0 --dry-run < "$p" && patch -d "$dir" -p1 -f -F0 --no-backup-if-mismatch < "$p" ||
        { echo "el parche no aplica: $p"; exit 1; }
done
