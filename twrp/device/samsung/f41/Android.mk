LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),f41)
include $(LOCAL_PATH)/crypto_config.mk
$(info === F41 Android.mk: TARGET_DEVICE=$(TARGET_DEVICE) TW_F41_ENABLE_CRYPTO=$(TW_F41_ENABLE_CRYPTO) TARGET_KEYMASTER_VARIANT=$(TARGET_KEYMASTER_VARIANT) ===)
ifeq ($(TW_F41_ENABLE_CRYPTO),true)
F41_LOCAL_PATH := $(LOCAL_PATH)
TARGET_KEYMASTER_VARIANT := samsung
include $(F41_LOCAL_PATH)/crypto_blobs/Android.mk
include $(F41_LOCAL_PATH)/keymaster/Android.mk
endif
endif
