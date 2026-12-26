# TWRP 12.1 for Samsung Galaxy F41 (`SM-F415F`)

Complete device tree, Samsung TEEGRIS decryption configuration, and step-by-step build guide for **TWRP 12.1** on the **Samsung Galaxy F41** (`f41` / `SM-F415F`, Exynos 9611 / `universal9611`).

This configuration has been tested and verified end-to-end on real **SM-F415F** hardware running **LineageOS (Android 17)** with disabled `vbmeta` and a screen lock PIN enabled—including `dm-default-key` metadata decryption, FBEv2 PIN decryption, full `/data/media/0` access, and clean lockscreen survival when rebooting back into Android.

---

## Table of Contents

1. [Device Specifications & Partition Layout](#device-specifications--partition-layout)
2. [Verified Status](#verified-status)
3. [Device Tree Layout](#device-tree-layout)
4. [Prerequisites](#prerequisites)
5. [Step-by-Step Build Guide](#step-by-step-build-guide)
   - [Step 1: Sync the TWRP 12.1 Source Tree](#step-1-sync-the-twrp-121-source-tree)
   - [Step 2: Copy the Device Tree & Set Build Toggles](#step-2-copy-the-device-tree--set-build-toggles)
   - [Step 3: Stage TEEGRIS Crypto Files, VINTF Manifests & fstab](#step-3-stage-teegris-crypto-files-vintf-manifests--fstab)
   - [Step 4: Prepare DTB/DTBO and Build the Kernel](#step-4-prepare-dtbdtbo-and-build-the-kernel)
   - [Step 5: Configure the Build Environment & Lunch](#step-5-configure-the-build-environment--lunch)
   - [Step 6: Build & Stage Vendor Crypto Modules](#step-6-build--stage-vendor-crypto-modules)
   - [Step 7: Pre-Flight Checks & Build `recovery.img`](#step-7-pre-flight-checks--build-recoveryimg)
   - [Step 8: Slim the LZMA Ramdisk Under 16 MiB](#step-8-slim-the-lzma-ramdisk-under-16-mib)
   - [Step 9: Patch Boot Header v2 OS Version / Patch Level](#step-9-patch-boot-header-v2-os-version--patch-level)
   - [Step 10: Verify the Final `recovery.img`](#step-10-verify-the-final-recoveryimg)
   - [Step 11: Pack Odin-Flashable `twrp_f41.tar.md5`](#step-11-pack-odin-flashable-twrp_f41tarmd5)
   - [Building Without Decryption (Fallback Image)](#building-without-decryption-fallback-image)
6. [How Samsung TEEGRIS Decryption Works Here](#how-samsung-teegris-decryption-works-here)
7. [Included & Excluded Crypto Files](#included--excluded-crypto-files)
8. [Key Technical Fixes Explained](#key-technical-fixes-explained)
9. [Flashing Instructions (Odin)](#flashing-instructions-odin)
10. [Troubleshooting & Important Warnings](#troubleshooting--important-warnings)
11. [Known Harmless Messages](#known-harmless-messages)
12. [License](#license)

---

## Device Specifications & Partition Layout

| Property | Value |
| --- | --- |
| Device / Model | Samsung Galaxy F41 (`SM-F415F`) |
| Maintainer | `gamindeee` |
| Codename / OTA Asserts | `f41`, `f41dd`, `f41nsxx` |
| SoC / Platform | Samsung Exynos 9611 (`universal9611`) |
| Architecture | `arm64-v8a` (`cortex-a73`), 2nd arch `armeabi-v7a` (`cortex-a53`) |
| Display | `1080 × 2340` (`ABGR_8888`, brightness path `/sys/class/backlight/panel/brightness`, max `365`) |
| Storage | Internal UFS (`13520000.ufs`, `sda`–`sde`), MicroSD (`mmcblk0`), USB-OTG (`sdf`, controller `13200000.dwc3`) |
| Shipping API Level | `29` (Android 10) |
| Boot Image Header | Version `2`, page size `2048`, base `0x10000000`, board `SRPSG30B004RU` |
| Kernel / Ramdisk / DTB Offsets | Kernel `0x00008000`, Ramdisk `0x01000000`, Second `0xf0000000`, Tags `0x00000100`, DTB `0x02800000` (`0x12800000` physical) |
| Ramdisk Compression | LZMA (`BOARD_RAMDISK_USE_LZMA := true`) |
| Boot Partition Size | `61,865,984` bytes (~59.0 MiB) |
| DTBO Partition Size | `8,388,608` bytes (8.0 MiB) |
| Recovery Partition Size | `71,102,464` bytes (~67.8 MiB) |
| Cache Partition Size | `209,715,200` bytes (200.0 MiB) |
| Super Partition Size | `6,836,715,520` bytes (dynamic group `samsung_dynamic_partitions`: `6,832,521,216` bytes) |
| Logical Partitions | `system`, `system_ext`, `product`, `vendor`, `odm` |
| Kernel Encryption Support | Linux `4.14.357` with `CONFIG_DM_DEFAULT_KEY=y` and `CONFIG_ION_EXYNOS=y` |
| AVB Setting | `BOARD_AVB_ENABLE := false` (for unlocked bootloader with disabled `vbmeta`) |

---

## Verified Status

Tested on real **SM-F415F** hardware with **LineageOS (Android 17)**, disabled `vbmeta` (`256` bytes, `veritymode=disabled`), and a real lockscreen PIN:

- [x] Boots cleanly into TWRP 12.1 via **Power + Vol Up**
- [x] `dm-default-key` decrypts `/metadata`-protected userdata (`Successfully decrypted metadata encrypted data partition with new block device: '/dev/block/dm-5'`)
- [x] PIN prompt (`decrypt_pin`) appears automatically
- [x] `User 0 Decrypted Successfully!` / `Data successfully decrypted`
- [x] Real decrypted folders visible under `/data/media/0` (`Alarms`, `Android`, `DCIM`, `Documents`, `Download`, `Movies`, `Music`, `Pictures`, `TWRP`, etc.)
- [x] `tzdaemon` runs as `system` (`uid=1000`); `vendor.keymaster-4-0` and `vendor.gatekeeper-1-0` stay running on the first try
- [x] `keystore.crash_count=0` and `twrp.crash_counter=0`
- [x] Gatekeeper EFS file (`/mnt/vendor/efs/tee/srt/00000000-0000-0000-0000-474154454b45-2147483648`) stays owned by `system:system` with SELinux context `u:object_r:tee_efs_file:s0` both inside TWRP and after booting back into Android

---

## Supported Devices

| Device | Model / Codename | Status | Key Differences from F41 |
| --- | --- | --- | --- |
| **Samsung Galaxy F41** | `SM-F415F` (`f41`, `f41dd`, `f41nsxx`) | **Verified on hardware** | Reference tree (`TW_Y_OFFSET=100`, `TW_H_OFFSET=-100`, `exynos9611-f41_defconfig`) |
| **Samsung Galaxy M31 / M31 Prime** | `SM-M315F` (`m31`, `m31dd`, `m31nsxx`) | **Ported — untested on hardware** | `twrp/device/samsung/m31/` reuses F41's shared `crypto_blobs/`, `shims/`, `configs/crypto/`, `configs/fstab/`, `configs/kernel/exynos9611.cfg`, and `recovery/` overlay. Differences: `exynos9611-m31_defconfig` (only camera sensor flag differs from F41), `TW_Y_OFFSET=78` / `TW_H_OFFSET=-78`, 2-entry `m31` `recovery_dtbo` (`hw_rev` `0` and `1..255`), and `M315FXXU3CWA2` build fingerprint. |

For a local `m31` build, copy the shared folders from `twrp/device/samsung/f41/` (`crypto_blobs`, `shims`, `configs/crypto`, `configs/fstab`, `configs/kernel/exynos9611.cfg`, `recovery`) into `device/samsung/m31/`, then overlay `twrp/device/samsung/m31/` on top, use `exynos9611-m31_defconfig` with TeamWin's `android_device_samsung_m31` `recovery_dtbo` & `dtb.dtb`, and run `lunch twrp_m31-eng`. Only copy **one** device directory into `device/samsung/` at a time to avoid duplicate Soong module names.

---

## Device Tree Layout

All TWRP device files live under `twrp/device/samsung/f41/` (with M31 overrides under `twrp/device/samsung/m31/`):

```text
twrp/device/samsung/f41/
├── Android.mk                       # Includes crypto_blobs/Android.mk when crypto is enabled
├── AndroidProducts.mk               # Registers twrp_f41.mk and lunch target twrp_f41-eng
├── BoardConfig.mk                   # SoC, Boot Header v2, partition sizes, TWRP & crypto flags
├── crypto_config.mk                 # Toggle variables (TW_F41_ENABLE_CRYPTO, TW_F41_USE_PREBUILT_KERNEL)
├── device.mk                        # Screen size (1080×2340), dynamic partitions, crypto packages
├── twrp_f41.mk                      # Product name, model (SM-F415F), build fingerprint
├── configs/
│   ├── crypto/
│   │   ├── init.recovery.crypto.rc  # Boot sequence for keyring, /dev/tz*, EFS, daemons, HALs, relabeling
│   │   ├── framework_manifest.xml   # Copied to system/etc/vintf/manifest.xml so keystore2 starts cleanly
│   │   └── manifest.xml             # Copied to vendor/etc/vintf/manifest.xml (Keymaster 4.0 + Gatekeeper 1.0)
│   ├── fstab/
│   │   └── recovery.fstab.crypto    # Dual erofs/ext4 + FBEv2 & metadata_encryption mount flags for /data
│   └── kernel/
│       ├── exynos9611.cfg           # DTB config (exynos/exynos9610.dtb, custom1=0x000000ff)
│       └── f41.cfg                  # DTBO config (samsung/exynos9611-f41_swa_open_00.dtbo, custom1=0x000000ff)
├── crypto_blobs/
│   ├── Android.bp                   # Prebuilt targets (libcrypto-tm, libskeymaster4device) + Keymaster 4.0 service binary
│   ├── Android.mk                   # Phony target f41_crypto_recovery_files pulling in all 5 built modules
│   ├── keymaster_service.cpp        # Source for android.hardware.keymaster@4.0-service.samsung
│   └── vendor/                      # Minimal TEEGRIS blobs (~3.3 MB total)
│       ├── bin/                     # tzdaemon, tzts_daemon
│       ├── lib64/                   # libteecl, libuuid, libiwt, libcrypto-tm, libkeymaster_helper, libskeymaster4device
│       ├── lib64/hw/                # gatekeeper.exynos9611.so
│       └── tee/                     # 8 core trustlets + driver/00000000-0000-0000-0000-00535453540b
├── recovery/root/
│   ├── init.recovery.exynos9611.rc  # USB gadget controller, UFS symlinks, shutdown sync, crypto rc import
│   ├── init.recovery.usb.rc         # ConfigFS FunctionFS MTP rules (0x04E8/0x6860, ffs.mtp, /dev/usb-ffs/mtp)
│   └── system/etc/
│       ├── recovery.fstab           # Default non-crypto fstab (dual erofs/ext4, remount-ro options)
│       └── twrp.flags               # Backup/flashable partitions (/mnt/vendor/efs, MicroSD, USB-OTG /dev/block/sdf1)
└── shims/libcrypto/
    ├── Android.bp                   # Builds vendor libshim_crypto.so (arm64)
    └── crypto.c                     # Compatibility shims for OpenSSL/BoringSSL symbol names used by libcrypto-tm.so
```

---

## Prerequisites

- **OS:** Ubuntu `22.04 LTS` (64-bit) recommended
- **CPU / RAM:** Multi-core x86_64 CPU, `16 GB+` RAM recommended
- **Disk Space:** `80 GB+` free (source sync + kernel build + `out/` + `ccache`)

Install required build packages and the `repo` tool:

```bash
sudo apt-get update
sudo apt-get install -y --no-install-recommends \
  bc bison build-essential ccache curl flex \
  g++-multilib gcc-multilib git git-lfs gnupg gperf \
  imagemagick lib32ncurses5-dev lib32readline-dev lib32z1-dev \
  liblz4-tool libncurses5 libncurses5-dev libsdl1.2-dev \
  libssl-dev libxml2 libxml2-utils lzop pngcrush \
  python-is-python3 python3 rsync schedtool squashfs-tools \
  xsltproc zip zlib1g-dev

sudo curl -fsSL https://storage.googleapis.com/git-repo-downloads/repo -o /usr/local/bin/repo
sudo chmod a+x /usr/local/bin/repo
```

Set your Git identity (required by `repo`):

```bash
git config --global user.name "builder"
git config --global user.email "builder@example.com"
git config --global color.ui false
```

---

## Step-by-Step Build Guide

Assuming you cloned this repository to `$REPO_DIR`:

```bash
export REPO_DIR="$PWD"          # Path to this repository
export TWRP_DIR="$HOME/twrp"    # Working directory for TWRP source & build output
export ENABLE_CRYPTO="true"     # "true" for TEEGRIS decryption, "false" for fallback image
export KERNEL_SOURCE="everline" # "everline" to compile Linux 4.14.357, "prebuilt" for 4.14.348 fallback
```

---

### Step 1: Sync the TWRP 12.1 Source Tree

Creates `$HOME/twrp` and downloads the minimal TWRP 12.1 manifest (shallow clone to save disk space and time):

```bash
mkdir -p "$TWRP_DIR"
cd "$TWRP_DIR"

repo init --depth=1 \
  -u https://github.com/minimal-manifest-twrp/platform_manifest_twrp_aosp.git \
  -b twrp-12.1

repo sync -c -j"$(nproc --all)" --force-sync --no-clone-bundle --no-tags --optimized-fetch --prune
```

---

### Step 2: Copy the Device Tree & Set Build Toggles

Copy `twrp/device/samsung/f41` into the synced TWRP tree, ensure the TEEGRIS daemon binaries are executable, and write `crypto_config.mk`:

```bash
cd "$TWRP_DIR"
mkdir -p device/samsung/f41
cp -a "$REPO_DIR/twrp/device/samsung/f41/." device/samsung/f41/

chmod 0755 \
  device/samsung/f41/crypto_blobs/vendor/bin/tzdaemon \
  device/samsung/f41/crypto_blobs/vendor/bin/tzts_daemon

cat > device/samsung/f41/crypto_config.mk <<EOF
TW_F41_ENABLE_CRYPTO := ${ENABLE_CRYPTO}
TW_F41_USE_PREBUILT_KERNEL := true
EOF
```

> **Why is `TW_F41_USE_PREBUILT_KERNEL := true` even when compiling the kernel?**
> Because the build system expects `prebuilt/Image`, `prebuilt/recovery_dtbo`, and `prebuilt/dtb/dtb.dtb` inside the device tree. In Step 4 we compile the Linux 4.14 kernel standalone with Clang 20 and place the resulting `Image` right at `device/samsung/f41/prebuilt/Image`. That keeps the kernel toolchain completely isolated from TWRP's older AOSP prebuilts.

---

### Step 3: Stage TEEGRIS Crypto Files, VINTF Manifests & fstab

When `ENABLE_CRYPTO=true`, copy the static TEEGRIS blobs, init script, VINTF manifests, and crypto-enabled `recovery.fstab` into `recovery/root/`:

```bash
cd "$TWRP_DIR"

if [ "$ENABLE_CRYPTO" = "true" ]; then
  mkdir -p \
    device/samsung/f41/recovery/root/system/etc/vintf \
    device/samsung/f41/recovery/root/vendor/bin/hw \
    device/samsung/f41/recovery/root/vendor/lib64/hw \
    device/samsung/f41/recovery/root/vendor/etc/vintf

  cp -rf device/samsung/f41/crypto_blobs/vendor/. device/samsung/f41/recovery/root/vendor/
  cp -f  device/samsung/f41/configs/crypto/init.recovery.crypto.rc device/samsung/f41/recovery/root/init.recovery.crypto.rc
  cp -f  device/samsung/f41/configs/crypto/framework_manifest.xml device/samsung/f41/recovery/root/system/etc/vintf/manifest.xml
  cp -f  device/samsung/f41/configs/crypto/manifest.xml device/samsung/f41/recovery/root/vendor/etc/vintf/manifest.xml
  cp -f  device/samsung/f41/configs/fstab/recovery.fstab.crypto device/samsung/f41/recovery/root/system/etc/recovery.fstab

  chmod 0644 \
    device/samsung/f41/recovery/root/system/etc/vintf/manifest.xml \
    device/samsung/f41/recovery/root/vendor/etc/vintf/manifest.xml
  chmod 0755 \
    device/samsung/f41/recovery/root/vendor/bin/tzdaemon \
    device/samsung/f41/recovery/root/vendor/bin/tzts_daemon
else
  sed -i '/^import \/init\.recovery\.crypto\.rc$/d' \
    device/samsung/f41/recovery/root/init.recovery.exynos9611.rc
fi
```

What gets staged here:
- `configs/crypto/framework_manifest.xml` → `system/etc/vintf/manifest.xml` (required so `keystore2` does not crash at boot)
- `configs/crypto/manifest.xml` → `vendor/etc/vintf/manifest.xml` (declares Keymaster 4.0 and Gatekeeper 1.0 HIDL HALs)
- `configs/fstab/recovery.fstab.crypto` → `system/etc/recovery.fstab` (adds `inlinecrypt`, `fileencryption=aes-256-xts:aes-256-cts:v2+inlinecrypt_optimized`, `metadata_encryption=aes-256-xts`, `keydirectory=/metadata/vold/metadata_encryption`, and `fscompress`)
- `configs/crypto/init.recovery.crypto.rc` → `init.recovery.crypto.rc`
- `crypto_blobs/vendor/*` → `recovery/root/vendor/*`

---

### Step 4: Prepare DTB/DTBO and Build the Kernel

First fetch the verified `recovery_dtbo` and `dtb.dtb` tables for SM-F415F:

```bash
cd "$TWRP_DIR"
mkdir -p device/samsung/f41/prebuilt/dtb

curl -fsSL \
  "https://raw.githubusercontent.com/TeamWin/android_device_samsung_f41/android-12.1/prebuilt/recovery_dtbo" \
  -o device/samsung/f41/prebuilt/recovery_dtbo

curl -fsSL \
  "https://raw.githubusercontent.com/TeamWin/android_device_samsung_f41/android-12.1/prebuilt/dtb/dtb.dtb" \
  -o device/samsung/f41/prebuilt/dtb/dtb.dtb
```

#### Option A (Recommended): Compile the Linux `4.14.357` Kernel with Clang 20

This builds the kernel with `CONFIG_DM_DEFAULT_KEY=y` enabled, which is required for Android metadata encryption (`dm-default-key`):

```bash
if [ "$KERNEL_SOURCE" = "everline" ]; then
  KSRC="$HOME/kernel-everline"
  KOUT="$HOME/kernel-everline-out"
  TC_DIR="$HOME/weebx-clang"
  rm -rf "$KSRC" "$KOUT" "$TC_DIR" /tmp/weebx-clang.tar.gz
  mkdir -p "$TC_DIR" "$KOUT"

  git clone --depth=1 -b lineage-23.2 \
    https://github.com/Parbindar7/android_kernel_samsung_universal9611.git \
    "$KSRC"

  curl -fsSL \
    "https://github.com/XSans0/WeebX-Clang/releases/download/WeebX-Clang-20.0.0git-release/WeebX-Clang-20.0.0git.tar.gz" \
    -o /tmp/weebx-clang.tar.gz
  tar -xzf /tmp/weebx-clang.tar.gz -C "$TC_DIR"
  rm -f /tmp/weebx-clang.tar.gz

  # Match both regular files and symlinks (bin/clang may be a symlink)
  CLANG_PATH="$(find "$TC_DIR" -maxdepth 3 \( -type f -o -type l \) -path "*/bin/clang" | head -n 1)"
  test -n "$CLANG_PATH" && test -x "$CLANG_PATH"
  TC_BIN="$(dirname "$CLANG_PATH")"
  echo "Using compiler: $("$TC_BIN/clang" --version | head -n 1)"

  (
    export PATH="$TC_BIN:$PATH"
    cd "$KSRC"
    make O="$KOUT" LLVM=1 CROSS_COMPILE=aarch64-linux-gnu- \
      CC=clang LD=ld.lld AS=llvm-as AR=llvm-ar \
      OBJDUMP=llvm-objdump READELF=llvm-readelf NM=llvm-nm \
      OBJCOPY=llvm-objcopy ARCH=arm64 exynos9611-f41_defconfig

    grep -q '^CONFIG_DM_DEFAULT_KEY=y$' "$KOUT/.config" || {
      echo "ERROR: CONFIG_DM_DEFAULT_KEY=y missing in kernel .config!"
      exit 1
    }
    grep -q '^CONFIG_ION_EXYNOS=y$' "$KOUT/.config" || {
      echo "WARNING: CONFIG_ION_EXYNOS=y is not set!"
    }

    make O="$KOUT" LLVM=1 CROSS_COMPILE=aarch64-linux-gnu- \
      CC=clang LD=ld.lld AS=llvm-as AR=llvm-ar \
      OBJDUMP=llvm-objdump READELF=llvm-readelf NM=llvm-nm \
      OBJCOPY=llvm-objcopy ARCH=arm64 -j"$(nproc --all)" Image
  )

  cp -f "$KOUT/arch/arm64/boot/Image" "$TWRP_DIR/device/samsung/f41/prebuilt/Image"
  strings "$TWRP_DIR/device/samsung/f41/prebuilt/Image" | grep -m 2 "Linux version 4.14" || true
  rm -rf "$KSRC" "$KOUT" "$TC_DIR"
fi
```

#### Option B (Fallback): Use the Prebuilt `4.14.348` Kernel Image

If you skip kernel compilation (for example when building a quick non-crypto fallback image):

```bash
if [ "$KERNEL_SOURCE" = "prebuilt" ]; then
  curl -fsSL \
    "https://raw.githubusercontent.com/TeamWin/android_device_samsung_f41/android-12.1/prebuilt/Image" \
    -o "$TWRP_DIR/device/samsung/f41/prebuilt/Image"
fi
```

Verify the three files are in place:

```bash
ls -lh "$TWRP_DIR/device/samsung/f41/prebuilt/" "$TWRP_DIR/device/samsung/f41/prebuilt/dtb/"
# Expected: Image, recovery_dtbo, dtb/dtb.dtb
```

---

### Step 5: Configure the Build Environment & Lunch

Enable `ccache` (5 GB, compressed) and select the `twrp_f41-eng` target:

```bash
cd "$TWRP_DIR"
export ALLOW_MISSING_DEPENDENCIES=true
export TW_F41_ENABLE_CRYPTO="$ENABLE_CRYPTO"

export USE_CCACHE=1
export CCACHE_DIR="$TWRP_DIR/out/.ccache"
export CCACHE_TEMPDIR="$CCACHE_DIR/tmp"
export CCACHE_EXEC="$(which ccache)"
mkdir -p "$CCACHE_TEMPDIR"
ccache -M 5G
ccache -o compression=true

source build/envsetup.sh
lunch twrp_f41-eng
```

Confirm the active build variables match what you expect:

```bash
for v in \
  TW_F41_ENABLE_CRYPTO \
  TW_INCLUDE_CRYPTO \
  TW_INCLUDE_CRYPTO_FBE \
  TW_INCLUDE_FBE_METADATA_DECRYPT \
  TW_USE_FSCRYPT_POLICY \
  TARGET_RECOVERY_FSTAB \
  VENDOR_SECURITY_PATCH \
  PLATFORM_VERSION \
  PLATFORM_SECURITY_PATCH; do
  echo "$v=$(get_build_var "$v" 2>/dev/null || echo '<unset>')"
done
```

With `ENABLE_CRYPTO=true`, you should see:
- `TW_INCLUDE_CRYPTO=true`
- `TW_INCLUDE_CRYPTO_FBE=true`
- `TW_INCLUDE_FBE_METADATA_DECRYPT=true`
- `TW_USE_FSCRYPT_POLICY=2`
- `TARGET_RECOVERY_FSTAB=device/samsung/f41/configs/fstab/recovery.fstab.crypto`
- `VENDOR_SECURITY_PATCH=2023-08-01`

---

### Step 6: Build & Stage Vendor Crypto Modules

*(Skip this step if `ENABLE_CRYPTO=false`.)*

Build the five vendor crypto modules that must be compiled against TWRP 12.1's libraries (`libshim_crypto`, `libkeymaster4`, `android.hardware.gatekeeper@1.0-impl`, `android.hardware.keymaster@4.0-service.samsung`, and `android.hardware.gatekeeper@1.0-service`), then copy them into `device/samsung/f41/recovery/root/vendor/`:

```bash
cd "$TWRP_DIR"

mka \
  libshim_crypto \
  libkeymaster4 \
  android.hardware.gatekeeper@1.0-impl \
  android.hardware.keymaster@4.0-service.samsung \
  android.hardware.gatekeeper@1.0-service \
  -j"$(nproc --all)"

PROD_OUT="$TWRP_DIR/out/target/product/f41"

copy_built() {
  local rel="$1"
  local dst="$2"
  if [ -f "$PROD_OUT/vendor/$rel" ]; then
    cp -f "$PROD_OUT/vendor/$rel" "$dst"
  elif [ -f "$PROD_OUT/system/vendor/$rel" ]; then
    cp -f "$PROD_OUT/system/vendor/$rel" "$dst"
  else
    echo "ERROR: Built artifact missing: vendor/$rel"
    exit 1
  fi
}

mkdir -p \
  device/samsung/f41/recovery/root/vendor/lib64/hw \
  device/samsung/f41/recovery/root/vendor/bin/hw

copy_built "lib64/libshim_crypto.so" \
  "device/samsung/f41/recovery/root/vendor/lib64/libshim_crypto.so"
copy_built "lib64/libkeymaster4.so" \
  "device/samsung/f41/recovery/root/vendor/lib64/libkeymaster4.so"
copy_built "lib64/hw/android.hardware.gatekeeper@1.0-impl.so" \
  "device/samsung/f41/recovery/root/vendor/lib64/hw/android.hardware.gatekeeper@1.0-impl.so"
copy_built "bin/hw/android.hardware.keymaster@4.0-service.samsung" \
  "device/samsung/f41/recovery/root/vendor/bin/hw/android.hardware.keymaster@4.0-service.samsung"
copy_built "bin/hw/android.hardware.gatekeeper@1.0-service" \
  "device/samsung/f41/recovery/root/vendor/bin/hw/android.hardware.gatekeeper@1.0-service"

chmod 0755 \
  device/samsung/f41/recovery/root/vendor/bin/tzdaemon \
  device/samsung/f41/recovery/root/vendor/bin/tzts_daemon \
  device/samsung/f41/recovery/root/vendor/bin/hw/android.hardware.keymaster@4.0-service.samsung \
  device/samsung/f41/recovery/root/vendor/bin/hw/android.hardware.gatekeeper@1.0-service
```

---

### Step 7: Pre-Flight Checks & Build `recovery.img`

When `ENABLE_CRYPTO=true`, double-check all 21 required staged files and critical `init.recovery.crypto.rc` rules before packing the ramdisk:

```bash
cd "$TWRP_DIR"
PROD_OUT="$TWRP_DIR/out/target/product/f41"

if [ "$ENABLE_CRYPTO" = "true" ]; then
  for f in \
    init.recovery.crypto.rc \
    system/etc/recovery.fstab \
    system/etc/vintf/manifest.xml \
    vendor/etc/vintf/manifest.xml \
    vendor/bin/tzdaemon \
    vendor/bin/tzts_daemon \
    vendor/bin/hw/android.hardware.keymaster@4.0-service.samsung \
    vendor/bin/hw/android.hardware.gatekeeper@1.0-service \
    vendor/lib64/libteecl.so \
    vendor/lib64/libuuid.so \
    vendor/lib64/libiwt.so \
    vendor/lib64/libcrypto-tm.so \
    vendor/lib64/libshim_crypto.so \
    vendor/lib64/libkeymaster_helper.so \
    vendor/lib64/libskeymaster4device.so \
    vendor/lib64/libkeymaster4.so \
    vendor/lib64/hw/gatekeeper.exynos9611.so \
    vendor/lib64/hw/android.hardware.gatekeeper@1.0-impl.so \
    vendor/tee/00000000-0000-0000-0000-4b45594d5354 \
    vendor/tee/00000000-0000-0000-0000-474154454b45 \
    vendor/tee/driver/00000000-0000-0000-0000-00535453540b; do
    test -f "device/samsung/f41/recovery/root/$f" || {
      echo "ERROR: Missing staged file device/samsung/f41/recovery/root/$f"
      exit 1
    }
  done

  grep -q '^[[:space:]]*install_keyring$' device/samsung/f41/recovery/root/init.recovery.crypto.rc
  grep -q 'resetprop ro.build.version.release 17' device/samsung/f41/recovery/root/init.recovery.crypto.rc
  grep -q '^[[:space:]]*user system$' device/samsung/f41/recovery/root/init.recovery.crypto.rc
  grep -q 'chcon -R u:object_r:tee_efs_file:s0 /mnt/vendor/efs/tee' device/samsung/f41/recovery/root/init.recovery.crypto.rc

  # Force a fresh copy of recovery/root and regenerate ramdisk-files.sha256sum
  rm -f "$PROD_OUT/obj/PACKAGING/recovery_intermediates/ramdisk_files-timestamp"
fi

mka recoveryimage -j"$(nproc --all)"
```

---

### Step 8: Slim the LZMA Ramdisk Under 16 MiB

**Why this step is required:** Samsung's S-Boot bootloader truncates recovery ramdisks larger than ~16–20 MiB, causing an instant reboot loop. When crypto binaries and libraries are included, the compressed ramdisk can cross 15 MiB. The script below safely removes unused non-English language packs, extra CJK/fallback fonts, and unused stock `res/images/` icons, recompresses the `cpio` archive with LZMA (`preset=6`, 8 MiB dictionary), updates the Boot Header v2 sizes/offsets and SHA-1 ID, and preserves all permissions and symlinks intact.

```bash
cd "$TWRP_DIR/out/target/product/f41"

python3 - <<'PY'
import hashlib, lzma, struct
from pathlib import Path

img_path = Path("recovery.img")
data = img_path.read_bytes()
assert data[:8] == b"ANDROID!", f"Bad boot magic: {data[:8]!r}"

k_sz, k_addr, r_sz, r_addr, s_sz, s_addr, tags, page, hver, osver = struct.unpack("<10I", data[8:48])
rec_dtbo_sz, rec_dtbo_off, hdr_sz = struct.unpack("<IQI", data[1632:1648])
dtb_sz, dtb_addr = struct.unpack("<IQ", data[1648:1660])
align = lambda n: ((n + page - 1) // page) * page

limit = 15 * 1024 * 1024
print(f"Initial compressed ramdisk: {r_sz:,} bytes ({r_sz / 1048576:.2f} MiB)")

if r_sz <= limit:
    print("Ramdisk already <= 15.00 MiB; no pruning needed.")
else:
    k_off = page
    r_off = k_off + align(k_sz)
    s_off = r_off + align(r_sz)
    dtb_off = rec_dtbo_off + align(rec_dtbo_sz)

    kern = data[k_off:k_off + k_sz]
    rdata = data[r_off:r_off + r_sz]
    second = data[s_off:s_off + s_sz]
    dtbo = data[rec_dtbo_off:rec_dtbo_off + rec_dtbo_sz]
    dtb = data[dtb_off:dtb_off + dtb_sz]

    if rdata[:2] != b"\x5d\x00":
        raise RuntimeError(f"Unexpected ramdisk compression magic: {rdata[:8].hex()}")
    cpio = lzma.decompress(rdata, format=lzma.FORMAT_ALONE)

    def should_drop(name):
        if name.startswith("res/images/") and name not in (
            "res/images/font.png",
            "res/images/fastbootd.png",
            "res/images/dummyfile",
        ):
            return True
        if name in (
            "twres/fonts/DroidSansFallback.ttf",
            "twres/fonts/NotoSansCJKjp-Regular.ttf",
            "twres/fonts/Sinhala.ttf",
        ):
            return True
        if name.startswith("twres/languages/") and not name.endswith("/en.xml"):
            return True
        return False

    out_cpio = bytearray()
    dropped_count = 0
    dropped_bytes = 0
    i = 0
    while i + 110 <= len(cpio):
        assert cpio[i:i + 6] == b"070701", f"Bad cpio magic at {i}"
        start = i
        fields = [int(cpio[i + 6 + 8 * j:i + 6 + 8 * (j + 1)], 16) for j in range(13)]
        fs, ns = fields[6], fields[11]
        i += 110
        name = cpio[i:i + ns].rstrip(b"\x00").decode("utf-8", errors="replace")
        i = (i + ns + 3) & ~3
        end = (i + fs + 3) & ~3
        if name == "TRAILER!!!":
            out_cpio.extend(cpio[start:end])
            break
        if should_drop(name):
            dropped_count += 1
            dropped_bytes += fs
        else:
            out_cpio.extend(cpio[start:end])
        i = end

    print(f"Dropped {dropped_count} unused UI/font/lang files ({dropped_bytes / 1048576:.2f} MiB raw)")
    new_rdata = lzma.compress(bytes(out_cpio), format=lzma.FORMAT_ALONE, preset=6)
    new_r_sz = len(new_rdata)
    print(f"New compressed ramdisk: {new_r_sz:,} bytes ({new_r_sz / 1048576:.2f} MiB)")

    new_rec_dtbo_off = page + align(k_sz) + align(new_r_sz) + align(s_sz)
    hdr = bytearray(data[:page])
    struct.pack_into("<I", hdr, 16, new_r_sz)
    struct.pack_into("<IQI", hdr, 1632, rec_dtbo_sz, new_rec_dtbo_off, hdr_sz)

    sha = hashlib.sha1()
    for blob in (kern, new_rdata, second, dtbo, dtb):
        sha.update(blob)
        sha.update(struct.pack("<I", len(blob)))
    hdr[576:608] = sha.digest().ljust(32, b"\x00")

    pad = lambda b: b + (b"\x00" * ((-len(b)) % page))
    rebuilt = bytes(hdr) + pad(kern) + pad(new_rdata) + pad(second) + pad(dtbo) + pad(dtb)
    img_path.write_bytes(rebuilt)
    print(f"Rebuilt recovery.img: {len(rebuilt):,} bytes ({len(rebuilt) / 1048576:.2f} MiB)")
PY
```

---

### Step 9: Patch Boot Header v2 OS Version / Patch Level

*(Skip this step if `ENABLE_CRYPTO=false`.)*

**Why this step is required:** Samsung's TEEGRIS ICCC module reads the OS version and patch level from the booted image header. Setting `os_version=17.0.0` and `os_patch_level=2099-12` (encoded as `0x2200063c`) prevents Keymaster from rejecting keys created by an Android 17 ROM.

```bash
cd "$TWRP_DIR/out/target/product/f41"

if [ "$ENABLE_CRYPTO" = "true" ]; then
  python3 - <<'PY'
import struct
from pathlib import Path

p = Path("recovery.img")
data = bytearray(p.read_bytes())
assert data[:8] == b"ANDROID!", f"Bad boot magic: {data[:8]!r}"

old_osver = struct.unpack_from("<I", data, 44)[0]
os_ver = ((17 & 0x7f) << 14) | ((0 & 0x7f) << 7) | (0 & 0x7f)
os_pl = (((2099 - 2000) & 0x7f) << 4) | (12 & 0xf)
new_osver = (os_ver << 11) | os_pl
struct.pack_into("<I", data, 44, new_osver)
p.write_bytes(data)

print(f"Patched os_version/os_patch_level: 0x{old_osver:08x} -> 0x{new_osver:08x} (17.0.0 / 2099-12)")
PY
fi
```

---

### Step 10: Verify the Final `recovery.img`

Run all safety checks before flashing anything to a phone:

```bash
cd "$TWRP_DIR/out/target/product/f41"

# 1. Partition size limit (71,102,464 bytes)
IMG_SIZE=$(stat -c%s recovery.img)
MAX_SIZE=71102464
echo "recovery.img size: ${IMG_SIZE} bytes (max ${MAX_SIZE} bytes)"
test "$IMG_SIZE" -le "$MAX_SIZE"

# 2. Boot Header v2, ramdisk < 16 MiB, no DTB overlap, DT_TABLE_MAGIC, osver
ENABLE_CRYPTO="$ENABLE_CRYPTO" python3 - <<'PY'
import os, struct

with open("recovery.img", "rb") as f:
    hdr = f.read(2048)
    assert hdr[:8] == b"ANDROID!"
    k_sz, k_addr, r_sz, r_addr, s_sz, s_addr, tags, page, hver, osver = struct.unpack("<10I", hdr[8:48])
    assert hver == 2, f"Expected header_version=2, got {hver}"
    rec_dtbo_sz, rec_dtbo_off, hdr_sz = struct.unpack("<IQI", hdr[1632:1648])
    dtb_sz, dtb_addr = struct.unpack("<IQ", hdr[1648:1660])

    if os.environ.get("ENABLE_CRYPTO") == "true":
        assert osver == 0x2200063c, f"Unexpected osver=0x{osver:08x}"
    assert r_sz < 16 * 1024 * 1024, f"Ramdisk too large: {r_sz} bytes"
    assert dtb_addr == 0x12800000, f"Unexpected dtb_addr=0x{dtb_addr:x}"
    assert r_addr + r_sz < dtb_addr, "Ramdisk overlaps DTB!"
    assert rec_dtbo_sz > 64 and dtb_sz > 64

    align = lambda n: ((n + page - 1) // page) * page
    f.seek(rec_dtbo_off)
    dtbo_hdr = f.read(64)
    f.seek(rec_dtbo_off + align(rec_dtbo_sz))
    dtb_hdr = f.read(64)

    dt_magic = b"\xd7\xb7\xab\x1e"
    assert dtbo_hdr[:4] == dt_magic, "recovery_dtbo missing DT_TABLE_MAGIC"
    assert dtb_hdr[:4] == dt_magic, "dtb missing DT_TABLE_MAGIC"
    assert struct.unpack(">I", dtb_hdr[52:56])[0] == 0x000000ff, "Unexpected dtb custom1"

    print(f"OK: h_ver={hver}, ramdisk={r_sz/1048576:.2f} MiB, osver=0x{osver:08x}, dtb_addr=0x{dtb_addr:x}")
PY

# 3. Crypto contents, permissions, fstab flags, DT_NEEDED shared libs, and ramdisk-files.txt
if [ "$ENABLE_CRYPTO" = "true" ]; then
  grep -q 'fileencryption=' recovery/root/system/etc/recovery.fstab
  grep -q 'metadata_encryption=' recovery/root/system/etc/recovery.fstab

  for b in \
    vendor/bin/tzdaemon \
    vendor/bin/tzts_daemon \
    vendor/bin/hw/android.hardware.keymaster@4.0-service.samsung \
    vendor/bin/hw/android.hardware.gatekeeper@1.0-service; do
    test -x "recovery/root/$b" || { echo "ERROR: Not executable: $b"; exit 1; }
  done

  for c in \
    system/bin/keystore2 \
    system/bin/hwservicemanager \
    system/bin/servicemanager \
    system/bin/resetprop \
    system/bin/vold_prepare_subdirs \
    system/lib64/libkeymaster4support.so \
    system/lib64/libkeymaster4_1support.so \
    system/lib64/libkeymaster_messages.so \
    system/lib64/libkeymaster_portable.so \
    system/lib64/android.hardware.keymaster@4.0.so \
    system/lib64/android.hardware.keymaster@4.1.so \
    system/lib64/android.hardware.gatekeeper@1.0.so; do
    test -e "recovery/root/$c" || { echo "ERROR: Missing core crypto file: $c"; exit 1; }
  done

  MISSING_LIB=0
  for elf in \
    vendor/bin/tzdaemon \
    vendor/bin/tzts_daemon \
    vendor/bin/hw/android.hardware.keymaster@4.0-service.samsung \
    vendor/bin/hw/android.hardware.gatekeeper@1.0-service \
    vendor/lib64/libteecl.so \
    vendor/lib64/libuuid.so \
    vendor/lib64/libiwt.so \
    vendor/lib64/libcrypto-tm.so \
    vendor/lib64/libshim_crypto.so \
    vendor/lib64/libkeymaster_helper.so \
    vendor/lib64/libskeymaster4device.so \
    vendor/lib64/libkeymaster4.so \
    vendor/lib64/hw/gatekeeper.exynos9611.so \
    vendor/lib64/hw/android.hardware.gatekeeper@1.0-impl.so; do
    for lib in $(readelf -d "recovery/root/$elf" 2>/dev/null | sed -n 's/.*Shared library: \[\(.*\)\]/\1/p'); do
      if [ ! -e "recovery/root/vendor/lib64/$lib" ] && \
         [ ! -e "recovery/root/vendor/lib64/hw/$lib" ] && \
         [ ! -e "recovery/root/system/lib64/$lib" ] && \
         [ ! -e "recovery/root/system/lib64/bootstrap/$lib" ]; then
        echo "MISSING DEP: $elf -> $lib"
        MISSING_LIB=1
      fi
    done
  done
  test "$MISSING_LIB" -eq 0

  for r in \
    init.recovery.crypto.rc \
    system/etc/vintf/manifest.xml \
    vendor/etc/vintf/manifest.xml \
    vendor/bin/tzdaemon \
    vendor/bin/hw/android.hardware.keymaster@4.0-service.samsung \
    vendor/tee/00000000-0000-0000-0000-4b45594d5354; do
    grep -qx "$r" recovery/root/ramdisk-files.txt || { echo "ERROR: Missing in ramdisk-files.txt: $r"; exit 1; }
  done
  echo "All crypto, fstab, DT_NEEDED, and ramdisk-files checks passed."
fi
```

---

### Step 11: Pack Odin-Flashable `twrp_f41.tar.md5` & Disabled `vbmeta.img`

Odin expects a POSIX `ustar` tar archive with an appended MD5 checksum footer. You can also generate the exact 256-byte disabled `vbmeta.img` (`AVB0`, `flags=1`, `avbtool 1.2.0`, SHA-256 `aafca00ca6b2d917854d6240a2e20dbb6b9dbbe09edb39d4fe2b04a7d50ee67a`) and pack a combined tar for one-shot Odin flashing:

```bash
cd "$TWRP_DIR/out/target/product/f41"

python3 - <<'PY'
import hashlib, struct
from pathlib import Path

hdr = bytearray(256)
hdr[0:4] = b"AVB0"
struct.pack_into(">II", hdr, 4, 1, 0)
struct.pack_into(">Q", hdr, 112, 0)
struct.pack_into(">I", hdr, 120, 1)
rel = b"avbtool 1.2.0"
hdr[128:128 + len(rel)] = rel
assert hashlib.sha256(hdr).hexdigest() == "aafca00ca6b2d917854d6240a2e20dbb6b9dbbe09edb39d4fe2b04a7d50ee67a"
Path("vbmeta.img").write_bytes(hdr)
PY

tar -H ustar -c recovery.img > twrp_f41.tar
md5sum -t twrp_f41.tar >> twrp_f41.tar
mv twrp_f41.tar twrp_f41.tar.md5

tar -H ustar -c recovery.img vbmeta.img > twrp_f41_with_vbmeta.tar
md5sum -t twrp_f41_with_vbmeta.tar >> twrp_f41_with_vbmeta.tar
mv twrp_f41_with_vbmeta.tar twrp_f41_with_vbmeta.tar.md5

ls -lh recovery.img vbmeta.img twrp_f41.tar.md5 twrp_f41_with_vbmeta.tar.md5
```

Outputs:
- `recovery.img` — raw recovery image (for flashing from inside an existing recovery)
- `vbmeta.img` — exact 256-byte disabled `vbmeta` (`veritymode=disabled`)
- `twrp_f41.tar.md5` — recovery only (for Odin's **AP** slot)
- `twrp_f41_with_vbmeta.tar.md5` — recovery + disabled `vbmeta.img` (for one-shot Odin **AP** slot flash)

---

### Building Without Decryption (Fallback Image)

To build a clean fallback recovery without TEEGRIS crypto binaries, rerun Steps 2–11 with:

```bash
export ENABLE_CRYPTO="false"
export KERNEL_SOURCE="prebuilt"   # Optional: faster, uses prebuilt 4.14.348 kernel
```

Keep a working `ENABLE_CRYPTO=false` `twrp_f41.tar.md5` saved on your PC so you can always recover quickly via Odin if testing a new ROM or kernel change.

---

## How Samsung TEEGRIS Decryption Works Here

This is the exact sequence executed by `init.recovery.crypto.rc` when TWRP boots:

1. **`on init`**
   - Runs `install_keyring` to create the `fscrypt` keyring inside `_ses` so `vold`/`fscrypt` can load decryption keys.
   - Sets `ro.hardware.gatekeeper=exynos9611` and `keymaster_ver=4.0`.
   - Runs `resetprop ro.build.version.release 17` so `libkeymaster_helper.so` (`nwd_configure()`) matches Android 17 ROM key metadata (`key_os_version=170000`).
2. **`on fs`**
   - Sets ownership and permissions on TEEGRIS character devices: `/dev/tzdev`, `/dev/tziwsock`, `/dev/tziwshmem`, `/dev/tzirs`, `/dev/s5p-smem`, and `/dev/tzic`.
3. **`on post-fs`**
   - Mounts `/dev/block/by-name/efs` at `/mnt/vendor/efs` (read-write, `errors=remount-ro`).
   - Creates `/mnt/vendor/efs/tee`, `/mnt/vendor/efs/DAK`, and `/dev/socket/iwt/ca`.
   - Starts `tz_service` (`/vendor/bin/tzdaemon`) running as **`user system` / `group system readproc`** (matching Android's `uid=1000` / `gid=1000`).
4. **`on property:vendor.tzdaemon=Ready`**
   - Sets `vendor.TEEGRIS.loaded=true`, writes `1` to `/proc/iccc_ready`, and starts `tzts_service` (`/vendor/bin/tzts_daemon`).
5. **`on boot`**
   - Starts `servicemanager` and `hwservicemanager`.
6. **`on property:vendor.tzts_daemon=Ready && property:hwservicemanager.ready=true`**
   - Starts `vendor.keymaster-4-0` (`android.hardware.keymaster@4.0-service.samsung`) and `vendor.gatekeeper-1-0` (`android.hardware.gatekeeper@1.0-service`).
7. **Decryption**
   - TWRP decrypts `/metadata`-wrapped userdata via `dm-default-key` → `/dev/block/dm-5`.
   - TWRP detects the user's PIN, opens `decrypt_pin`, verifies it via Gatekeeper + Keymaster inside TEEGRIS, and mounts decrypted `/data`.
8. **`on property:twrp.decrypt.done=true` & `on property:sys.powerctl=*`**
   - Runs `chown -R system:system /mnt/vendor/efs/tee` and `chcon -R u:object_r:tee_efs_file:s0 /mnt/vendor/efs/tee` so every Gatekeeper/TEE object remains owned by `system:system` with the exact SELinux label required by Android in Enforcing mode—even if the user rebooted after a wrong PIN attempt.

---

## Included & Excluded Crypto Files

### Included (`crypto_blobs/vendor/` — ~3.3 MB uncompressed)

| Directory | Files | Purpose |
| --- | --- | --- |
| `vendor/bin/` | `tzdaemon`, `tzts_daemon` | TEEGRIS userspace daemon and trusted storage daemon |
| `vendor/lib64/` | `libteecl.so`, `libuuid.so`, `libiwt.so`, `libcrypto-tm.so`, `libkeymaster_helper.so`, `libskeymaster4device.so` | TEEGRIS client libs, crypto lib, Samsung Keymaster 4.0 implementation |
| `vendor/lib64/hw/` | `gatekeeper.exynos9611.so` | Gatekeeper hardware module |
| `vendor/tee/` | `00000000-0000-0000-0000-000000010081`, `00000000-0000-0000-0000-000000020081`, `00000000-0000-0000-0000-000000534b4d` (`SKM`), `00000000-0000-0000-0000-0000534b504d` (`SKPM`), `00000000-0000-0000-0000-474154454b45` (`GATEKE`), `00000000-0000-0000-0000-4b45594d5354` (`KEYMST`), `00000000-0000-0000-0000-505256544545` (`PRVTEE`), `00000000-0000-0000-0000-656e676d6f64` (`engmod`) | Required TEEGRIS trustlets for Keymaster, Gatekeeper, and secure storage |
| `vendor/tee/driver/` | `00000000-0000-0000-0000-00535453540b` (`STST`) | TEEGRIS secure storage driver trustlet |

### Built During Compile (from source in this repo)

- `libshim_crypto.so` — built from `shims/libcrypto/crypto.c` (bridges `OPENSSL_sk_*` and `ASN1_TIME_set_posix` symbols onto `libcrypto-tm.so`)
- `android.hardware.keymaster@4.0-service.samsung` — built from `crypto_blobs/keymaster_service.cpp`
- `libkeymaster4.so`, `android.hardware.gatekeeper@1.0-impl.so`, `android.hardware.gatekeeper@1.0-service` — built from the TWRP 12.1 tree

### Intentionally Excluded (not needed for `/data` decryption)

- `vaultkeeperd` — requires `libdsms_vendor.so` and is not referenced by `libskeymaster4device.so` or `libkeymaster_helper.so`.
- Non-crypto trustlets (`SEC_FR` ~8.3 MB, `FINGER`, `HDCP`, `WVDRM`, `BIOSUB`, `mst_TA`, `4d53546d7374`, `VLTKPR`, `VLTKDV`, `tui/`) — excluded to keep the compressed ramdisk safely below S-Boot's 16 MiB limit.

---

## Key Technical Fixes Explained

### Hardware, Mount & USB Fixes

1. **Screen height (`device.mk`):** Changed `TARGET_SCREEN_HEIGHT` from `2400` to `2340` to match the real SM-F415F panel reported by S-Boot (`LCD[1080 2340]`).
2. **USB-OTG block node (`twrp.flags`):** Internal UFS uses `sda`–`sde` (LUNs 0–4), so `/usb-otg` was moved from `/dev/block/sda1` (`/dev/block/sda`) to `/dev/block/sdf1` (`/dev/block/sdf`).
3. **Backup & flash flags (`twrp.flags`):** Added `display`, `backup=1`, and `flashimg=1` to `/boot`, `/recovery`, `/dtbo`, `/vbmeta`, and `/super_image`.
4. **Dual `erofs` / `ext4` entries (`recovery.fstab` & `recovery.fstab.crypto`):** Listed `erofs` (`ro`, without `barrier=1`) before `ext4` (`ro,barrier=1`) for `system`, `system_ext`, `vendor`, `product`, and `odm` to fix `erofs_parse_options: Unrecognized mount option "barrier=1"`.
5. **Safer mount options (`recovery.fstab` & `recovery.fstab.crypto`):** Replaced `errors=panic` with `errors=remount-ro` on `/metadata`, `/cache`, `/mnt/vendor/efs`, and `/mnt/vendor/cpefs`, and dropped `sync` from `/metadata` (`sda24`).
6. **USB gadget controller (`init.recovery.exynos9611.rc`):** Added `setprop sys.usb.controller 13200000.dwc3` under `on init` to stop `-19` bind loops when switching to `mtp,adb`.
7. **Clean shutdown flush (`init.recovery.exynos9611.rc`):** Added `exec -- /system/bin/sync` under `on shutdown` so buffered writes flush before SoC reset.
8. **ConfigFS FunctionFS MTP (`init.recovery.usb.rc`):** Because `TW_EXCLUDE_DEFAULT_USB_INIT := true` skips legacy USB init and the kernel uses `CONFIG_USB_CONFIGFS_F_MTP=y` / `CONFIG_USB_F_FS=y` (no `/dev/mtp_usb`), added `init.recovery.usb.rc` to create `ffs.mtp`, mount `/dev/usb-ffs/mtp`, and bind `mtp` / `mtp,adb` with Samsung IDs `0x04E8` / `0x6860` while keeping ADB rules in `init.rc`. Verified working on SM-F415F hardware.
9. **Single EFS/CPEFS entries with comma-separated fstab v2 flags (`recovery.fstab` & `recovery.fstab.crypto`):** Removed `/efs` / `/mnt/vendor/efs` and `/cpefs` / `/mnt/vendor/cpefs` from `twrp.flags` and put `display="EFS",backup=1` and `display="CPEFS",backup=1` inside the comma-separated 5th column (`wait,check,display="EFS",backup=1` and `wait,check,nofail,display="CPEFS",backup=1`, with no `flags=` prefix or semicolons). This fixes `/efs` busy errors, `E:Unable to locate parent partition '/mnt/vendor/efs' of '/mnt/vendor/cpefs'`, and ensures TWRP's fstab v2 parser (`Process_TW_Flags` with `source_separator = ','`) applies `Display_Name` and `Can_Be_Backed_Up`.
10. **Device-mapper CLI (`device.mk` + explicit staging into `recovery/root/system/bin/dmctl`):** Because AOSP's `dmctl` does not set `recovery_available: true`, the build explicitly compiles and stages `$OUT/system/bin/dmctl` into `recovery/root/system/bin/dmctl` (with `DT_NEEDED` verification) so you can inspect or unmap `dm-*` devices from the recovery shell (`dmctl delete userdata`).

### Boot & Decryption Fixes

8. **Ramdisk under 16 MiB:** Slims unused UI/font/language assets and recompresses with LZMA (`preset=6`) so S-Boot loads the recovery image cleanly without truncating the ramdisk.
9. **Framework VINTF manifest (`framework_manifest.xml`):** Copied to `system/etc/vintf/manifest.xml` so `keystore2` starts reliably (`keystore.crash_count=0`).
10. **OS version matching (`0x2200063c` + `resetprop 17`):** Patches Boot Header v2 `os_version`/`os_patch_level` to `17.0.0` / `2099-12` and sets `ro.build.version.release=17` at init so Keymaster matches keys created by Android 17.
11. **`install_keyring` under `on init`:** Creates the `fscrypt` keyring inside `_ses` before decryption runs.
12. **Kernel with `CONFIG_DM_DEFAULT_KEY=y`:** Compiles Linux `4.14.357` with Clang 20 so `dm-default-key` metadata decryption works on `/dev/block/dm-5`.
13. **Gatekeeper EFS ownership & SELinux label fix (critical!):**
    - *Root cause:* TEEGRIS updates `/mnt/vendor/efs/tee/srt/00000000-0000-0000-0000-474154454b45-2147483648` (`474154454b45` = ASCII `GATEKE`) by writing a temp dotfile (`.00000000-...`) and renaming it. Previously, TWRP ran `tzdaemon` as `user root` under `u:r:recovery:s0`, leaving that file owned by `root:root` with label `u:object_r:unlabeled:s0`. When booting back into Android (SELinux Enforcing), Android's `tzdaemon` (`uid=1000`) hit `avc: denied` / `EACCES` (`error 13`), breaking PIN unlock and causing `"password already set"` errors.
    - *Permanent fix:* Run `tz_service` (`/vendor/bin/tzdaemon`) as `user system` / `group system readproc`, and run `chown -R system:system /mnt/vendor/efs/tee` + `chcon -R u:object_r:tee_efs_file:s0 /mnt/vendor/efs/tee` on both `twrp.decrypt.done=true` and `sys.powerctl=*`.

---

## Flashing Instructions (Odin)

1. Make sure the **bootloader is unlocked**.
2. Boot the phone into **Download Mode**.
3. Open **Odin** on your PC:
   - Load `twrp_f41_with_vbmeta.tar.md5` (recovery + disabled `vbmeta.img`) or `twrp_f41.tar.md5` (recovery only, if disabled `vbmeta` is already flashed) into the **AP** slot.
   - Open the **Options** tab and **uncheck Auto Reboot**.
   - Click **Start** and wait for `PASS!`.
4. Hold **Power + Volume Down** briefly until the screen turns black, then **immediately** hold **Power + Volume Up** to boot straight into TWRP. (Booting Android before entering TWRP once can allow stock recovery restoration on some ROMs.)
5. Always keep a **disabled `vbmeta.img`** flashed on SM-F415F. Flashing stock `vbmeta.img` extracted from AP alongside a custom recovery or ROM sends the device straight to Download Mode.

---

## Troubleshooting & Important Warnings

### 1. Metadata decryption fails with `swd_key_upgrade() returns -38`

Keymaster binds `/metadata` encryption keys to the active `vendor_patchlevel`:
- **Disabled `vbmeta`** (`256` bytes, `veritymode=disabled`): `vendor_patchlevel` falls back to **`20190101`**.
- **Stock enforcing `vbmeta`**: `vendor_patchlevel` is **`20230801`**.

If `/metadata` was originally created under stock `vbmeta` (`20230801`) and you later switch to disabled `vbmeta` (`20190101`), Keymaster refuses to downgrade the key (`swd_key_upgrade() returns -38`).

**Fix (one time only):** While staying on disabled `vbmeta`, wipe **`Metadata`** and run **Format Data (`yes`)**, then boot Android and set your screen lock PIN again.

### 2. `Format Data` fails with `ERROR: 255` / `Error: In use by the system!`

If TWRP auto-mapped `/dev/block/dm-5` over `/dev/block/sda32` on boot and you tapped **Cancel** on the PIN prompt, `make_f2fs` cannot format it (`dmsetup` is not included in the ramdisk).

**Fix:**
1. Go to **Wipe → Advanced Wipe → check `Metadata`** → swipe to wipe.
2. Go to **Reboot → Recovery**.
3. Go to **Wipe → Format Data → type `yes`**.

### 3. Switching between crypto and non-crypto builds

Keep a known-good `ENABLE_CRYPTO=false` `twrp_f41.tar.md5` saved so you can always flash back via Odin without losing access to recovery.

---

## Known Harmless Messages

These messages can appear in the TWRP log/UI and do not affect normal operation or decryption:

- `Failed to mount '/efs' (Device or resource busy)` — `/dev/block/by-name/efs` is already mounted at `/mnt/vendor/efs` by `init.recovery.crypto.rc`.
- `E:[MTP] could not open MTP driver, errno: 2` — MTP kernel gadget node is unavailable in this recovery build.
- Display offsets `TW_Y_OFFSET := 100` and `TW_H_OFFSET := -100` — minor visual padding adjustments for the camera cutout area.
- `tzts_daemon` runs as `user root` — confirmed not to affect Gatekeeper EFS file ownership or SELinux labels in verified testing.
- *Verified on hardware:* `ro.twrp.version=3.7.1_12-gamindeee`, **Mount → Enable MTP** works in Windows File Explorer, `/system/bin/dmctl` works and lists all 6 `dm-*` devices, zero `/efs` busy errors, zero `E:Unable to locate parent partition` errors, single `/mnt/vendor/efs` and `/mnt/vendor/cpefs` entries, `E:[MTP] could not open MTP driver, errno: 2` is gone, `/dev/usb-ffs/mtp/ep0` and `ffs.mtp` are created with Samsung `idVendor=0x04e8`, and TEEGRIS crypto + Gatekeeper EFS labels (`system:system`, `u:object_r:tee_efs_file:s0`) show zero regressions.
- *Pending rebuild (if pushing the latest fstab fix):* confirm `Display_Name: EFS` / `CPEFS` and `Can_Be_Backed_Up` appear in `recovery.log` after switching to comma-separated fstab v2 flags.

---

## License

Device tree configuration, shims, and service code follow the **Apache License 2.0** headers included in their respective source files.
