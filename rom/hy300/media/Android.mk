# Bibliotecas de las apps preinstaladas: en una app de sistema Android no las extrae del APK,
# asi que van en <app>/lib/arm (clase ETC: son copias intactas de las del APK).
LOCAL_PATH := $(call my-dir)

include $(CLEAR_VARS)
LOCAL_MODULE := HY300VLC_libcxx_shared
LOCAL_MODULE_CLASS := ETC
LOCAL_SRC_FILES := HY300VLC/libc++_shared.so
LOCAL_MODULE_STEM := libc++_shared.so
LOCAL_MODULE_PATH := $(TARGET_OUT_PRODUCT)/app/HY300VLC/lib/arm
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := HY300VLC_libmla
LOCAL_MODULE_CLASS := ETC
LOCAL_SRC_FILES := HY300VLC/libmla.so
LOCAL_MODULE_STEM := libmla.so
LOCAL_MODULE_PATH := $(TARGET_OUT_PRODUCT)/app/HY300VLC/lib/arm
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := HY300VLC_libvlc
LOCAL_MODULE_CLASS := ETC
LOCAL_SRC_FILES := HY300VLC/libvlc.so
LOCAL_MODULE_STEM := libvlc.so
LOCAL_MODULE_PATH := $(TARGET_OUT_PRODUCT)/app/HY300VLC/lib/arm
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := HY300VLC_libvlcjni
LOCAL_MODULE_CLASS := ETC
LOCAL_SRC_FILES := HY300VLC/libvlcjni.so
LOCAL_MODULE_STEM := libvlcjni.so
LOCAL_MODULE_PATH := $(TARGET_OUT_PRODUCT)/app/HY300VLC/lib/arm
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := HY300CastBay_libandroidx.graphics.path
LOCAL_MODULE_CLASS := ETC
LOCAL_SRC_FILES := HY300CastBay/libandroidx.graphics.path.so
LOCAL_MODULE_STEM := libandroidx.graphics.path.so
LOCAL_MODULE_PATH := $(TARGET_OUT_PRODUCT)/app/HY300CastBay/lib/arm
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := HY300CastBay_libcxx_shared
LOCAL_MODULE_CLASS := ETC
LOCAL_SRC_FILES := HY300CastBay/libc++_shared.so
LOCAL_MODULE_STEM := libc++_shared.so
LOCAL_MODULE_PATH := $(TARGET_OUT_PRODUCT)/app/HY300CastBay/lib/arm
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := HY300CastBay_libcastbay_protocol
LOCAL_MODULE_CLASS := ETC
LOCAL_SRC_FILES := HY300CastBay/libcastbay_protocol.so
LOCAL_MODULE_STEM := libcastbay_protocol.so
LOCAL_MODULE_PATH := $(TARGET_OUT_PRODUCT)/app/HY300CastBay/lib/arm
include $(BUILD_PREBUILT)

# Los APK se copian intactos: android_app_import los reescribia y se perdian las firmas v2/v3.
# VLC 3.7.1 de download.videolan.org (sha256 a6a7f940...) y CastBay 1.11.0 de F-Droid (e6566086...).
include $(CLEAR_VARS)
LOCAL_MODULE := HY300VLC
LOCAL_MODULE_CLASS := ETC
LOCAL_SRC_FILES := HY300VLC.apk
LOCAL_MODULE_STEM := HY300VLC.apk
LOCAL_MODULE_PATH := $(TARGET_OUT_PRODUCT)/app/HY300VLC
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := HY300CastBay
LOCAL_MODULE_CLASS := ETC
LOCAL_SRC_FILES := HY300CastBay.apk
LOCAL_MODULE_STEM := HY300CastBay.apk
LOCAL_MODULE_PATH := $(TARGET_OUT_PRODUCT)/app/HY300CastBay
include $(BUILD_PREBUILT)

