LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),f41)
include $(call all-subdir-makefiles,$(LOCAL_PATH))
endif
