# Galaxy F41 (`SM-F415F`) — TWRP 12.1 Cloud Build

This repository includes a standalone **TWRP 12.1** device tree for the **Samsung Galaxy F41 (`f41` / `SM-F415F`)** based on [Parbindar7](https://github.com/Parbindar7)'s Exynos 9611 repositories, plus a **GitHub Actions** workflow that compiles `recovery.img` and packs an Odin-flashable `twrp_f41.tar.md5`.

## Repository layout

- `.github/workflows/build.yml` — GitHub Actions workflow (`ubuntu-22.04`)
- `twrp/device/samsung/f41/` — Complete TWRP 12.1 device tree (`BoardConfig.mk`, `twrp_f41.mk`, `device.mk`, `Android.mk`, `AndroidProducts.mk`, kernel `dtbo`/`dtb` cfgs, `recovery.fstab`, `twrp.flags`, `init.recovery.exynos9611.rc`, plus optional `crypto_blobs/`, `shims/libcrypto/`, `configs/crypto/`, and `configs/fstab/recovery.fstab.crypto`)
- `f41_notes_and_patches/` — Optional reference patch guides for external kernel, ROM, vendor, and SELinux issues (not copied during the TWRP build)

## Changelog (TWRP fixes from `last_kmsg` analysis)

- **`device.mk`**: Fixed `TARGET_SCREEN_HEIGHT` from `2400` to `2340` to match the real SM-F415F panel reported by S-Boot (`LCD[1080 2340]`).
- **`recovery/root/system/etc/twrp.flags`**:
  - Fixed `/usb-otg` from `/dev/block/sda1` / `/dev/block/sda` (internal UFS uses `sda–sde`, LUNs 0–4) to `/dev/block/sdf1` / `/dev/block/sdf`.
  - Added `display`, `backup=1`, and `flashimg=1` flags to `/boot` and `/recovery`.
- **`recovery/root/system/etc/recovery.fstab`**:
  - Dual-listed clean `erofs` (`ro`, without `barrier=1`) before `ext4` (`ro,barrier=1`) for all dynamic partitions (`system`, `system_ext`, `vendor`, `product`, `odm`) to fix `erofs_parse_options: Unrecognized mount option "barrier=1"`.
  - Changed `/metadata` (`sda24`) to `noatime,nosuid,nodev,discard,journal_checksum,data=ordered,errors=remount-ro` (dropped `sync` and `errors=panic`).
  - Changed `/cache` (`sda28`) to include `barrier=1` and `errors=remount-ro` instead of `errors=panic`.
  - Changed `/mnt/vendor/efs` and `/mnt/vendor/cpefs` from `errors=panic` to `errors=remount-ro`.
- **`recovery/root/init.recovery.exynos9611.rc`**:
  - Added `setprop sys.usb.controller 13200000.dwc3` under `on init` to prevent the USB gadget `-19` bind loop when switching to `mtp,adb`.
  - Added `on shutdown` → `exec -- /system/bin/sync` to flush buffered writes (e.g., `pigz` on `sda28`) before reset.
  - Added `import /init.recovery.crypto.rc` (active only when `enable_crypto=true`; harmlessly skipped otherwise).
- **Optional Samsung TEEGRIS `/data` decryption (`enable_crypto` workflow toggle)**:
  - Default `enable_crypto: "true"` enables `TW_INCLUDE_CRYPTO`, `TW_INCLUDE_CRYPTO_FBE`, `TW_INCLUDE_FBE_METADATA_DECRYPT`, and `TW_USE_FSCRYPT_POLICY := 2` with `VENDOR_SECURITY_PATCH := 2023-08-01` and `configs/fstab/recovery.fstab.crypto` matching [Parbindar7](https://github.com/Parbindar7)'s `fileencryption=aes-256-xts:aes-256-cts:v2+inlinecrypt_optimized,metadata_encryption=aes-256-xts,keydirectory=/metadata/vold/metadata_encryption,fscompress`.
  - Bundles minimal verified blobs (~3.3 MB uncompressed) from `Parbindar7` `lineage-24.0` (`tzdaemon`, `tzts_daemon`, `libteecl.so`, `libuuid.so`, `libiwt.so`, `libcrypto-tm.so`, `libkeymaster_helper.so`, `libskeymaster4device.so`, `hw/gatekeeper.exynos9611.so`, plus 9 TEEGRIS trustlets: `000000010081`, `000000020081`, `SKM`, `SKPM`, `GATEKE`, `KEYMST`, `PRVTEE`, `engmod`, and `driver/STST`), builds `libshim_crypto` from `Parbindar7`'s `crypto.c`, and builds `android.hardware.keymaster@4.0-service.samsung` from `LineageOS/android_hardware_samsung` (`lineage-19.1` `hidl/keymaster/`).
  - **Intentionally skipped blobs**: `vaultkeeperd` (requires `libdsms_vendor.so`, not present in `Parbindar7`'s repos and unused by `libskeymaster4device.so` / `libkeymaster_helper.so`), plus non-crypto trustlets (`SEC_FR` 8.3 MB, `FINGER`, `HDCP`, `WVDRM`, `BIOSUB`, `mst_TA`, `4d53546d7374`, `VLTKPR`, `VLTKDV`, `tui/`).
  - Setting `enable_crypto: "false"` builds the exact verified non-crypto base recovery.

## How to build on GitHub Actions

1. Push this repository to a **public** GitHub repository (free unlimited Actions minutes).
2. Open the **Actions** tab on GitHub and enable workflows if prompted.
3. Select **Build TWRP for Galaxy F41** on the left.
4. Click **Run workflow**, choose the kernel branch (`lineage-24.0`, `lineage-23.2`, or `lineage-24.0-KSUN`) and `enable_crypto` (`true` to test TEEGRIS decryption, or `false` for the proven non-crypto fallback), and click **Run workflow**.
5. When the job completes, download `recovery.img` and `twrp_f41.tar.md5` directly from the **Releases** tab (or from **Artifacts** → `twrp-f41-recovery` on the run's **Summary** page). The workflow automatically checks that `recovery.img` fits inside `71106560` bytes (~67.8 MB) and reuses a compressed 5 GB `ccache`.

## Notes before flashing & testing crypto

- Flash `twrp_f41.tar.md5` in Odin's **AP** slot with **Auto Reboot** unchecked, then immediately boot into Recovery (**Power + Vol Up**).
- If coming from stock One UI, flash a disabled `vbmeta.img` before or alongside TWRP.
- When testing `enable_crypto=true`, test booting **without** a lockscreen PIN first, then **with** a PIN/password. If `/data` fails to decrypt, pull `/tmp/recovery.log` and `adb logcat -d` so we can diagnose any TEEGRIS/Keymaster message.
- Keep a known-good `enable_crypto=false` `twrp_f41.tar.md5` handy as an instant fallback.

