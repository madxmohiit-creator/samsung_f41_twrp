LOCAL_PATH := $(call my-dir)

ifeq ($(TW_F41_ENABLE_CRYPTO),true)

include $(CLEAR_VARS)
LOCAL_MODULE := f41_crypto_recovery_files
LOCAL_MODULE_TAGS := optional
LOCAL_MODULE_CLASS := ETC
LOCAL_MODULE_PATH := $(TARGET_RECOVERY_ROOT_OUT)/vendor/lib64
LOCAL_REQUIRED_MODULES := \
    libshim_crypto \
    libkeymaster4 \
    android.hardware.gatekeeper@1.0-impl \
    android.hardware.keymaster@4.0-service.samsung \
    android.hardware.gatekeeper@1.0-service
include $(BUILD_PHONY_PACKAGE)

endif
