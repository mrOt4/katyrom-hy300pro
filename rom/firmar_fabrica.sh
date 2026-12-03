#!/bin/bash
# En el PC: vuelve a firmar con las claves propias las apps de fabrica que iban con las claves publicas de prueba.
# Parte siempre de hy300_hdmi_original_testkeys/ (sin tocar) y escribe en hy300/hdmi/.
set -e
cd "$(dirname "$0")"
K=${HY300_CLAVES:-<claves>}
S=/opt/android-sdk/build-tools/37.0.0/apksigner
firmar() {
    $S sign --min-sdk-version 30 --v4-signing-enabled false --key "$K/$2.pk8" --cert "$K/$2.x509.pem" \
        --out "hy300/hdmi/system/$1" "hy300_hdmi_original_testkeys/system/$1"
    $S verify "hy300/hdmi/system/$1"
    echo "firmado con $2: $1"
}
firmar app/AwLiveTv/AwLiveTv.apk platform
firmar priv-app/VideoInputService/VideoInputService.apk releasekey
