# Inherit base AOSP telephony product
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/emulated_storage.mk)

# Inherit TWRP configuration
$(call inherit-product, vendor/twrp/config/common.mk)

# Inherit device configuration
$(call inherit-product, device/samsung/m31/device.mk)

PRODUCT_DEVICE := m31
PRODUCT_NAME := twrp_m31
PRODUCT_BRAND := samsung
PRODUCT_MODEL := SM-M315F
PRODUCT_MANUFACTURER := samsung
PRODUCT_GMS_CLIENTID_BASE := android-samsung-ss

PRODUCT_BUILD_PROP_OVERRIDES += \
    PRIVATE_BUILD_DESC="m31nsxx-user 12 SP1A.210812.016 M315FXXU3CWA2 release-keys"

BUILD_FINGERPRINT := samsung/m31nsxx/m31:12/SP1A.210812.016/M315FXXU3CWA2:user/release-keys
