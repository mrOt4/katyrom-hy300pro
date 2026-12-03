# Ajustes propios del HY300 sobre aosp_tv_arm (lo copia e incluye tools/aosp12_build/build_tv.sh).
# Perfil de poca memoria de Android TV (el proyector tiene 1 GB de RAM).
$(call inherit-product, device/google/atv/products/atv_lowram_defaults.mk)

# La base TV declara que archivos puede tener system; se admiten los del perfil de poca memoria
# (pila de red dentro de system_server) y nuestro hy300.rc.
PRODUCT_ARTIFACT_PATH_REQUIREMENT_ALLOWED_LIST += \
    system/apex/com.android.tethering.inprocess.capex \
    system/app/PlatformCaptivePortalLogin/% \
    system/priv-app/InProcessNetworkStack/% \
    system/priv-app/PlatformNetworkPermissionConfig/% \
    system/etc/init/hy300.rc

PRODUCT_COPY_FILES += \
    device/hy300/hy300.rc:$(TARGET_COPY_OUT_SYSTEM)/etc/init/hy300.rc \
    device/hy300/keylayout/sunxi-ir.kl:$(TARGET_COPY_OUT_PRODUCT)/usr/keylayout/sunxi-ir.kl \
    device/hy300/keylayout/sunxi-ir-vendor.kl:$(TARGET_COPY_OUT_PRODUCT)/usr/keylayout/sunxi-ir-vendor.kl \
    device/hy300/bootanimation.zip:$(TARGET_COPY_OUT_PRODUCT)/media/bootanimation.zip

# El HAL de audio de fabrica no tiene get_audio_port y se cierra si se le llama (al conectar un
# auricular). Parche frameworks_av-audio.
PRODUCT_SYSTEM_PROPERTIES += \
    ro.hy300.audio.no_get_audio_port=true

# Escritorio en YUV por el plano de video, como Android 11: evita la banda verde de la izquierda.
# Necesita 6 bufferes de pantalla (con 2 la interfaz se atasca). Parche frameworks_native-yuv.
PRODUCT_SYSTEM_PROPERTIES += \
    debug.hy300.fb_format=513 \
    ro.surface_flinger.max_frame_buffer_acquired_buffers=6

# Volumen: el HAL de fabrica aplica el volumen del altavoz y de los auriculares (tabla de 20 pasos en
# /vendor/etc/tvconfig/audio_config.ini) y las curvas de Android del vendor son planas. Se le envia cada
# paso, como hacia Android 11. Parche frameworks_base-volumen.
PRODUCT_SYSTEM_PROPERTIES += \
    ro.hy300.audio.hal_volume=true \
    ro.config.media_vol_steps=20

# Salida de audio: el HAL de fabrica solo conecta el codec con el procesador de sonido (audio de la
# entrada HDMI) y solo pasa a los auriculares cuando se le dice la salida activa. Se le envia al
# arrancar y al enchufar, como hacia Android 11. Parche frameworks_base-zzzzaudio-salida.
PRODUCT_SYSTEM_PROPERTIES += \
    ro.hy300.audio.output_route=true

# Sonido del HDMI por Bluetooth: con la entrada HDMI en pantalla y unos cascos A2DP conectados, se le
# dice al HAL que la salida es A2DP y un AudioPatch lleva su captura a los cascos, como hacia Android
# 11. Necesita la propiedad anterior. Parche frameworks_base-zzzzzaudio-bt.
PRODUCT_SYSTEM_PROPERTIES += \
    ro.hy300.audio.hdmi_bt=true

# Ventilador: aviso y apagado si deja de girar, como hacia Android 11. Parche frameworks_base-zventilador.
PRODUCT_SYSTEM_PROPERTIES += \
    ro.hy300.fan_guard=true

# Launcher propio como escritorio de inicio (device/hy300/launcher; sustituye a TvSampleLeanbackLauncher).
PRODUCT_PACKAGES += \
    HY300Launcher

# VLC (lo requiere el launcher), CastBay y las bibliotecas de ambos.
PRODUCT_PACKAGES += \
    HY300CastBay \
    HY300VLC_libcxx_shared \
    HY300VLC_libmla \
    HY300VLC_libvlc \
    HY300VLC_libvlcjni \
    HY300CastBay_libandroidx.graphics.path \
    HY300CastBay_libcxx_shared \
    HY300CastBay_libcastbay_protocol

# Claves de firma propias (fuera del proyecto; se montan en device/hy300/claves al compilar).
PRODUCT_DEFAULT_DEV_CERTIFICATE := device/hy300/claves/releasekey

# Tecla raton del mando.
PRODUCT_PACKAGES += \
    hy300_irmouse
PRODUCT_ARTIFACT_PATH_REQUIREMENT_ALLOWED_LIST += \
    system/bin/hy300_irmouse
