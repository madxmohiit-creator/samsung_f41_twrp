LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),f41)
include $(LOCAL_PATH)/crypto_config.mk
ifeq ($(TW_F41_ENABLE_CRYPTO),true)
include $(LOCAL_PATH)/crypto_blobs/Android.mk
endif
endif
