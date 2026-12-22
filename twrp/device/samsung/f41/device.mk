DEVICE_PATH := device/samsung/f41

# Dynamic partitions
PRODUCT_USE_DYNAMIC_PARTITIONS := true

# Display
TARGET_SCREEN_WIDTH := 1080
TARGET_SCREEN_HEIGHT := 2340

# Shipping API level
PRODUCT_SHIPPING_API_LEVEL := 29

# Optional Samsung TEEGRIS FBEv2 + metadata encryption (enabled via workflow toggle)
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

# Prebuilt TEEGRIS daemons, libraries, and minimal trustlets from Parbindar7 lineage-24.0
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/crypto_blobs/vendor/bin/tzdaemon:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/bin/tzdaemon \
    $(DEVICE_PATH)/crypto_blobs/vendor/bin/tzts_daemon:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/bin/tzts_daemon \
    $(DEVICE_PATH)/crypto_blobs/vendor/lib64/libteecl.so:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/lib64/libteecl.so \
    $(DEVICE_PATH)/crypto_blobs/vendor/lib64/libuuid.so:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/lib64/libuuid.so \
    $(DEVICE_PATH)/crypto_blobs/vendor/lib64/libiwt.so:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/lib64/libiwt.so \
    $(DEVICE_PATH)/crypto_blobs/vendor/lib64/libcrypto-tm.so:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/lib64/libcrypto-tm.so \
    $(DEVICE_PATH)/crypto_blobs/vendor/lib64/libkeymaster_helper.so:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/lib64/libkeymaster_helper.so \
    $(DEVICE_PATH)/crypto_blobs/vendor/lib64/libskeymaster4device.so:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/lib64/libskeymaster4device.so \
    $(DEVICE_PATH)/crypto_blobs/vendor/lib64/hw/gatekeeper.exynos9611.so:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/lib64/hw/gatekeeper.exynos9611.so \
    $(DEVICE_PATH)/crypto_blobs/vendor/tee/00000000-0000-0000-0000-000000010081:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/tee/00000000-0000-0000-0000-000000010081 \
    $(DEVICE_PATH)/crypto_blobs/vendor/tee/00000000-0000-0000-0000-000000020081:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/tee/00000000-0000-0000-0000-000000020081 \
    $(DEVICE_PATH)/crypto_blobs/vendor/tee/00000000-0000-0000-0000-000000534b4d:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/tee/00000000-0000-0000-0000-000000534b4d \
    $(DEVICE_PATH)/crypto_blobs/vendor/tee/00000000-0000-0000-0000-0000534b504d:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/tee/00000000-0000-0000-0000-0000534b504d \
    $(DEVICE_PATH)/crypto_blobs/vendor/tee/00000000-0000-0000-0000-474154454b45:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/tee/00000000-0000-0000-0000-474154454b45 \
    $(DEVICE_PATH)/crypto_blobs/vendor/tee/00000000-0000-0000-0000-4b45594d5354:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/tee/00000000-0000-0000-0000-4b45594d5354 \
    $(DEVICE_PATH)/crypto_blobs/vendor/tee/00000000-0000-0000-0000-505256544545:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/tee/00000000-0000-0000-0000-505256544545 \
    $(DEVICE_PATH)/crypto_blobs/vendor/tee/00000000-0000-0000-0000-656e676d6f64:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/tee/00000000-0000-0000-0000-656e676d6f64 \
    $(DEVICE_PATH)/crypto_blobs/vendor/tee/driver/00000000-0000-0000-0000-00535453540b:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/tee/driver/00000000-0000-0000-0000-00535453540b \
    $(DEVICE_PATH)/configs/crypto/init.recovery.crypto.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.crypto.rc \
    $(DEVICE_PATH)/configs/crypto/manifest.xml:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/etc/vintf/manifest.xml
endif

