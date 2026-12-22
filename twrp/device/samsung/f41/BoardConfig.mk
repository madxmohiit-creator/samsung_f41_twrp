DEVICE_PATH := device/samsung/f41
include $(DEVICE_PATH)/crypto_config.mk

# Minimal manifest compatibility
ALLOW_MISSING_DEPENDENCIES := true
BUILD_BROKEN_DUP_RULES := true

# Architecture
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := cortex-a73

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := cortex-a53

# Platform
TARGET_BOARD_PLATFORM := universal9611
TARGET_BOOTLOADER_BOARD_NAME := exynos9611
TARGET_SOC := exynos9611
BOARD_VENDOR := samsung

# OTA Asserts
TARGET_OTA_ASSERT_DEVICE := f41,f41dd,f41nsxx

# Boot Image (Header v2 - from Parbindar7 universal9611-common)
BOARD_BOOTIMG_HEADER_VERSION := 2
BOARD_KERNEL_BASE := 0x10000000
BOARD_KERNEL_OFFSET := 0x00008000
BOARD_SECOND_OFFSET := 0xf0000000
BOARD_KERNEL_PAGESIZE := 2048
BOARD_RAMDISK_OFFSET := 0x01000000
BOARD_TAGS_OFFSET := 0x00000100
BOARD_DTB_OFFSET := 0x00000000
BOARD_KERNEL_CMDLINE := loop.max_part=7

BOARD_MKBOOTIMG_ARGS := \
    --base $(BOARD_KERNEL_BASE) \
    --pagesize $(BOARD_KERNEL_PAGESIZE) \
    --dtb_offset $(BOARD_DTB_OFFSET) \
    --kernel_offset $(BOARD_KERNEL_OFFSET) \
    --ramdisk_offset $(BOARD_RAMDISK_OFFSET) \
    --tags_offset $(BOARD_TAGS_OFFSET) \
    --header_version $(BOARD_BOOTIMG_HEADER_VERSION) \
    --second_offset $(BOARD_SECOND_OFFSET)

# Kernel source (Linux 4.14.357)
BOARD_KERNEL_IMAGE_NAME := Image
TARGET_KERNEL_SOURCE := kernel/samsung/universal9611
TARGET_KERNEL_CONFIG := exynos9611-f41_defconfig
TARGET_KERNEL_ARCH := arm64
TARGET_KERNEL_HEADER_ARCH := arm64
TARGET_KERNEL_CLANG_COMPILE := true

# DTB / DTBO
BOARD_KERNEL_SEPARATED_DTBO := true
BOARD_DTBO_CFG := $(DEVICE_PATH)/configs/kernel/f41.cfg
BOARD_INCLUDE_DTB_IN_BOOTIMG := true
BOARD_DTB_CFG := $(DEVICE_PATH)/configs/kernel/exynos9611.cfg
BOARD_INCLUDE_RECOVERY_DTBO := true

# Partition sizes (Galaxy F41 SM-F415F)
BOARD_FLASH_BLOCK_SIZE := 262144
BOARD_BOOTIMAGE_PARTITION_SIZE := 61865984
BOARD_DTBOIMG_PARTITION_SIZE := 8388608
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 71106560
BOARD_CACHEIMAGE_PARTITION_SIZE := 209715200
BOARD_USES_METADATA_PARTITION := true
BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE := ext4
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true
BOARD_USES_FULL_RECOVERY_IMAGE := true

# Dynamic partitions
BOARD_SUPER_PARTITION_SIZE := 6836715520
BOARD_SUPER_PARTITION_GROUPS := samsung_dynamic_partitions
BOARD_SAMSUNG_DYNAMIC_PARTITIONS_SIZE := 6832521216
BOARD_SAMSUNG_DYNAMIC_PARTITIONS_PARTITION_LIST := system system_ext product vendor odm

# Recovery
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery/root/system/etc/recovery.fstab
TARGET_RECOVERY_PIXEL_FORMAT := ABGR_8888
TARGET_SCREEN_DENSITY := 420
BOARD_ROOT_EXTRA_FOLDERS := efs
BOARD_ROOT_EXTRA_SYMLINKS := /efs:/factory

# Verified Boot (AVB)
BOARD_AVB_ENABLE := true
BOARD_AVB_MAKE_VBMETA_IMAGE_ARGS += --flags 3
BOARD_AVB_RECOVERY_ALGORITHM := SHA256_RSA4096
BOARD_AVB_RECOVERY_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_RECOVERY_ROLLBACK_INDEX := 1
BOARD_AVB_RECOVERY_ROLLBACK_INDEX_LOCATION := 1

# Anti-rollback override
PLATFORM_VERSION := 12
PLATFORM_SECURITY_PATCH := 2099-12-31
VENDOR_SECURITY_PATCH := 2099-12-31

# TWRP flags
TW_THEME := portrait_hdpi
TW_HAS_DOWNLOAD_MODE := true
TW_NO_REBOOT_BOOTLOADER := true
TW_INCLUDE_REPACKTOOLS := true
TW_INCLUDE_RESETPROP := true
TW_INCLUDE_FASTBOOTD := true
TW_INCLUDE_LPDUMP := true
TW_INCLUDE_LPTOOLS := true
TW_INCLUDE_NTFS_3G := true
TW_EXTRA_LANGUAGES := true
TW_USE_TOOLBOX := true
TW_NO_EXFAT_FUSE := true
TW_EXCLUDE_APEX := true
TW_EXCLUDE_DEFAULT_USB_INIT := true
TW_INPUT_BLACKLIST := "hbtp_vm"
TW_SCREEN_BLANK_ON_BOOT := true
TW_BRIGHTNESS_PATH := "/sys/class/backlight/panel/brightness"
TW_MAX_BRIGHTNESS := 365
TW_DEFAULT_BRIGHTNESS := 200
TARGET_USES_MKE2FS := true

# Optional Samsung TEEGRIS FBEv2 + metadata encryption (enabled via workflow toggle)
$(info === F41 BoardConfig.mk: TW_F41_ENABLE_CRYPTO=$(TW_F41_ENABLE_CRYPTO) ===)
ifeq ($(TW_F41_ENABLE_CRYPTO),true)
    TARGET_COPY_OUT_VENDOR := vendor
    TARGET_KEYMASTER_VARIANT := samsung
    TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/configs/fstab/recovery.fstab.crypto

    VENDOR_SECURITY_PATCH := 2023-08-01

    TW_INCLUDE_CRYPTO := true
    TW_INCLUDE_CRYPTO_FBE := true
    TW_INCLUDE_FBE_METADATA_DECRYPT := true
    TW_USE_FSCRYPT_POLICY := 2

    TARGET_RECOVERY_DEVICE_MODULES += \
        f41_crypto_recovery_files

    # Must use '=' (deferred expansion), NOT ':=', because TARGET_RECOVERY_ROOT_OUT
    # and TARGET_OUT_VENDOR_* are only defined later in core/envsetup.mk / core/Makefile.
    BOARD_RECOVERY_IMAGE_PREPARE = \
        set -e; \
        echo "=== F41: Preparing TEEGRIS crypto files in $(TARGET_RECOVERY_ROOT_OUT) ==="; \
        mkdir -p $(TARGET_RECOVERY_ROOT_OUT)/vendor/bin/hw $(TARGET_RECOVERY_ROOT_OUT)/vendor/lib64/hw $(TARGET_RECOVERY_ROOT_OUT)/vendor/etc/vintf; \
        cp -rf $(DEVICE_PATH)/crypto_blobs/vendor/. $(TARGET_RECOVERY_ROOT_OUT)/vendor/; \
        cp -f $(DEVICE_PATH)/configs/crypto/init.recovery.crypto.rc $(TARGET_RECOVERY_ROOT_OUT)/init.recovery.crypto.rc; \
        cp -f $(DEVICE_PATH)/configs/crypto/manifest.xml $(TARGET_RECOVERY_ROOT_OUT)/vendor/etc/vintf/manifest.xml; \
        cp -f $(TARGET_OUT_VENDOR_SHARED_LIBRARIES)/libshim_crypto.so $(TARGET_RECOVERY_ROOT_OUT)/vendor/lib64/; \
        cp -f $(TARGET_OUT_VENDOR_SHARED_LIBRARIES)/libkeymaster4.so $(TARGET_RECOVERY_ROOT_OUT)/vendor/lib64/; \
        cp -f $(TARGET_OUT_VENDOR_SHARED_LIBRARIES)/hw/android.hardware.gatekeeper@1.0-impl.so $(TARGET_RECOVERY_ROOT_OUT)/vendor/lib64/hw/; \
        cp -f $(TARGET_OUT_VENDOR_EXECUTABLES)/hw/android.hardware.keymaster@4.0-service.samsung $(TARGET_RECOVERY_ROOT_OUT)/vendor/bin/hw/; \
        cp -f $(TARGET_OUT_VENDOR_EXECUTABLES)/hw/android.hardware.gatekeeper@1.0-service $(TARGET_RECOVERY_ROOT_OUT)/vendor/bin/hw/; \
        chmod 0755 $(TARGET_RECOVERY_ROOT_OUT)/vendor/bin/tzdaemon $(TARGET_RECOVERY_ROOT_OUT)/vendor/bin/tzts_daemon $(TARGET_RECOVERY_ROOT_OUT)/vendor/bin/hw/android.hardware.keymaster@4.0-service.samsung $(TARGET_RECOVERY_ROOT_OUT)/vendor/bin/hw/android.hardware.gatekeeper@1.0-service
endif

