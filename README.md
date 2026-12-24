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
- **Samsung TEEGRIS `/data` FBEv2 + `metadata_encryption` decryption (`enable_crypto` workflow toggle — verified on Build #18)**:
  - Default `enable_crypto: "true"` enables `TW_INCLUDE_CRYPTO`, `TW_INCLUDE_CRYPTO_FBE`, `TW_INCLUDE_FBE_METADATA_DECRYPT`, and `TW_USE_FSCRYPT_POLICY := 2` with `VENDOR_SECURITY_PATCH := 2023-08-01` and `configs/fstab/recovery.fstab.crypto` matching [Parbindar7](https://github.com/Parbindar7)'s `fileencryption=aes-256-xts:aes-256-cts:v2+inlinecrypt_optimized,metadata_encryption=aes-256-xts,keydirectory=/metadata/vold/metadata_encryption,fscompress`.
  - Bundles minimal verified blobs (~3.3 MB uncompressed) from `Parbindar7` `lineage-24.0` (`tzdaemon`, `tzts_daemon`, `libteecl.so`, `libuuid.so`, `libiwt.so`, `libcrypto-tm.so`, `libkeymaster_helper.so`, `libskeymaster4device.so`, `hw/gatekeeper.exynos9611.so`, plus 9 TEEGRIS trustlets: `000000010081`, `000000020081`, `SKM`, `SKPM`, `GATEKE`, `KEYMST`, `PRVTEE`, `engmod`, and `driver/STST`), builds `libshim_crypto` from `Parbindar7`'s `crypto.c`, and builds `android.hardware.keymaster@4.0-service.samsung` from `LineageOS/android_hardware_samsung` (`lineage-19.1` `hidl/keymaster/`).
  - **Build #13–#18 crypto & boot fixes**:
    - Slims compressed LZMA ramdisk under `16 MiB` (asserted in CI) so S-Boot loads the recovery image cleanly without truncating the ramdisk.
    - Ships `configs/crypto/framework_manifest.xml` → `system/etc/vintf/manifest.xml` so `keystore2` starts cleanly (`keystore.crash_count=0`).
    - Patches Boot Header v2 `os_version`/`os_patch_level` to `0x2200063c` (`17.0.0` / `2099-12`) and sets `ro.build.version.release=17` via `resetprop` in `init.recovery.crypto.rc` to match Android 17 ROM keys.
    - Adds `install_keyring` under `on init` in `init.recovery.crypto.rc` so the `fscrypt` keyring exists in `_ses` for `vold`/`fscrypt` key loading.
    - Builds standalone kernel (`kernel_source: everline`, `kernel_branch: lineage-23.2` with `WeebX-Clang-20.0.0git` and proven `recovery_dtbo`/`dtb`) so `dm-default-key` metadata encryption works reliably.
    - Runs `tz_service` (`/vendor/bin/tzdaemon`) as `user system` / `group system readproc` and runs `chown -R system:system /mnt/vendor/efs/tee` + `chcon -R u:object_r:tee_efs_file:s0 /mnt/vendor/efs/tee` on both `twrp.decrypt.done=true` and `sys.powerctl=*` so TWRP never leaves Gatekeeper storage (`00000000-0000-0000-0000-474154454b45-2147483648`) owned by `root:root` or labeled `u:object_r:unlabeled:s0` (which otherwise breaks Android lockscreen unlock and PIN enrollment).
  - **Intentionally skipped blobs**: `vaultkeeperd` (requires `libdsms_vendor.so`, not present in `Parbindar7`'s repos and unused by `libskeymaster4device.so` / `libkeymaster_helper.so`), plus non-crypto trustlets (`SEC_FR` 8.3 MB, `FINGER`, `HDCP`, `WVDRM`, `BIOSUB`, `mst_TA`, `4d53546d7374`, `VLTKPR`, `VLTKDV`, `tui/`).
  - Setting `enable_crypto: "false"` builds the exact verified non-crypto base recovery.

## How to build on GitHub Actions

1. Push this repository to a **public** GitHub repository (free unlimited Actions minutes).
2. Open the **Actions** tab on GitHub and enable workflows if prompted.
3. Select **Build TWRP for Galaxy F41** on the left.
4. Click **Run workflow** with the defaults:
   - `kernel_branch`: `lineage-23.2` (keeps ION + `dm-default-key` matching the proven `dtbo`/`dtb`)
   - `kernel_source`: `everline` (builds 4.14.357 w/ WeebX Clang 20; `prebuilt` falls back to TeamWin 4.14.348)
   - `enable_crypto`: `true` (TEEGRIS FBEv2 decryption; `false` for the non-crypto fallback)
   - `build_target`: `recoveryimage`
5. When the job completes, download `recovery.img` and `twrp_f41.tar.md5` directly from the **Releases** tab (or from **Artifacts** → `twrp-f41-recovery` on the run's **Summary** page). The workflow verifies Boot Header v2, `ramdisk < 16 MiB`, `recovery.img <= 71102464` bytes, all staged crypto blobs, and `init.recovery.crypto.rc` safeguards, and reuses a compressed 5 GB `ccache`.

## Status & verified results (Build #18)

- Booted cleanly on **SM-F415F** with **LineageOS (Android 17)**, disabled `vbmeta` (`256` bytes, `veritymode=disabled`), and a real screen lock PIN.
- Verified end-to-end: `dm-default-key` metadata decryption (`/dev/block/dm-5`), PIN prompt (`decrypt_pin`), `User 0 Decrypted Successfully!`, readable `/data/media/0` folders, `tzdaemon` running as `system`, `keystore.crash_count=0`, `twrp.crash_counter=0`, and `/mnt/vendor/efs/tee/srt/00000000-0000-0000-0000-474154454b45-2147483648` preserved as `system:system` / `u:object_r:tee_efs_file:s0` both inside TWRP and back in LineageOS.

## Notes before flashing & troubleshooting

- Flash `twrp_f41.tar.md5` in Odin's **AP** slot with **Auto Reboot** unchecked, then immediately boot into Recovery (**Power + Vol Up**).
- Keep a **disabled `vbmeta.img`** flashed on SM-F415F (flashing stock `vbmeta.img` extracted from AP with a custom recovery/ROM sends the device straight to Download Mode).
- **Important `vbmeta` key rule:** Keymaster binds `/metadata` keys to the active `vendor_patchlevel` (`20190101` on disabled `vbmeta` vs `20230801` on stock enforcing `vbmeta`). If you switched from stock `vbmeta` to disabled `vbmeta`, wipe **`Metadata`** and **Format Data** once while on disabled `vbmeta` so LineageOS creates fresh matching keys — otherwise Keymaster refuses to downgrade (`swd_key_upgrade() returns -38`).
- **Format Data says `Error: In use by the system!`:** `dmsetup` is not included in the ramdisk, so if TWRP already mapped `/dev/block/dm-5` on boot and you tapped Cancel, go to **Wipe → Advanced Wipe → `Metadata`**, **Reboot → Recovery**, then **Wipe → Format Data → `yes`**.
- Keep a known-good `enable_crypto=false` `twrp_f41.tar.md5` handy as an instant fallback.

## Minor known harmless items

- `Failed to mount '/efs' (Device or resource busy)` (already mounted at `/mnt/vendor/efs`).
- `E:[MTP] could not open MTP driver, errno: 2`.
- Theme offsets `TW_Y_OFFSET=100` / `TW_H_OFFSET=-100`.
- `tzts_daemon` remains `user root` (did not affect Gatekeeper EFS ownership or SELinux labels in Build #18).
