#!/usr/bin/env bash
# Volcado en trozos (solo lectura) del eMMC del HY300 Pro por adb exec-out.
# Uso: scripts/dump_emmc_chunks.sh <serial>
# Reanudable: los trozos ya completos (tamano exacto) se saltan.
set -u

SERIAL="${1:?uso: $0 <serial>}"
OUT="${2:-$(dirname "$0")/../firmware/backup_actual/chunks}"
LOG="${3:-$(dirname "$0")/../logs/dump_chunks.log}"
TOTAL_MIB=7456          # 15269888 sectores * 512 / 1 MiB
CHUNK_MIB=256
TIMEOUT_S=240
TRIES=3

mkdir -p "$OUT"
log() { echo "$(date '+%F %T') $*" | tee -a "$LOG"; }

# Verificacion obligatoria: debe ser el proyector, nunca el telefono.
MODEL="$(adb -s "$SERIAL" shell getprop ro.product.model | tr -d '\r\n')"
if [ "$MODEL" != "HY300Pro" ]; then
    log "ABORTO: modelo '$MODEL' no es HY300Pro (serial $SERIAL)"
    exit 2
fi
log "Modelo verificado: $MODEL (serial $SERIAL)"

N=$(( (TOTAL_MIB + CHUNK_MIB - 1) / CHUNK_MIB ))
for ((i = 0; i < N; i++)); do
    skip=$(( i * CHUNK_MIB ))
    count=$(( TOTAL_MIB - skip ))
    (( count > CHUNK_MIB )) && count=$CHUNK_MIB
    want=$(( count * 1048576 ))
    f="$OUT/chunk_$(printf '%03d' "$i").img"

    if [ -f "$f" ] && [ "$(stat -c %s "$f")" -eq "$want" ]; then
        log "chunk $i/$((N-1)) ya completo, se salta"
        continue
    fi

    ok=0
    for ((t = 1; t <= TRIES; t++)); do
        log "chunk $i/$((N-1)) skip=${skip}M count=${count}M intento $t"
        timeout "$TIMEOUT_S" adb -s "$SERIAL" exec-out \
            "dd if=/dev/block/mmcblk0 bs=1M skip=$skip count=$count status=none" > "$f" 2>>"$LOG"
        rc=$?
        got=$(stat -c %s "$f")
        if [ "$rc" -eq 0 ] && [ "$got" -eq "$want" ]; then
            ok=1; break
        fi
        log "  FALLO rc=$rc bytes=$got esperado=$want"
        rm -f "$f"
        sleep 5
        timeout 30 adb -s "$SERIAL" wait-for-device
    done
    if [ "$ok" -ne 1 ]; then
        log "ABORTO: chunk $i fallo $TRIES veces"
        exit 1
    fi
done
log "FIN: todos los trozos completos"
