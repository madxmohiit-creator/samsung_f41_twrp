DEVICE_PATH := device/samsung/f41
include $(DEVICE_PATH)/crypto_config.mk

# Dynamic partitions
PRODUCT_USE_DYNAMIC_PARTITIONS := true

# Display
TARGET_SCREEN_WIDTH := 1080
TARGET_SCREEN_HEIGHT := 2340

# Shipping API level
PRODUCT_SHIPPING_API_LEVEL := 29

# Optional Samsung TEEGRIS FBEv2 + metadata encryption (enabled via workflow toggle)
$(info === F41 device.mk: TW_F41_ENABLE_CRYPTO=$(TW_F41_ENABLE_CRYPTO) ===)
ifeq ($(TW_F41_ENABLE_CRYPTO),true)
PRODUCT_SOONG_NAMESPACES += \
    $(DEVICE_PATH)/crypto_blobs \
    $(DEVICE_PATH)/shims/libcrypto

PRODUCT_PACKAGES += \
    libshim_crypto \
    libkeymaster4 \
    android.hardware.gatekeeper@1.0-service \
    android.hardware.gatekeeper@1.0-impl \
    android.hardware.keymaster@4.0-service.samsung
endif

