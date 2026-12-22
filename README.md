# Galaxy F41 (`SM-F415F`) — TWRP 12.1 Cloud Build

This repository includes a standalone **TWRP 12.1** device tree for the **Samsung Galaxy F41 (`f41` / `SM-F415F`)** based on [Parbindar7](https://github.com/Parbindar7)'s Exynos 9611 repositories, plus a **GitHub Actions** workflow that compiles `recovery.img` and packs an Odin-flashable `twrp_f41.tar.md5`.

## Repository layout

- `.github/workflows/build.yml` — GitHub Actions workflow (`ubuntu-22.04`)
- `twrp/device/samsung/f41/` — Complete TWRP 12.1 device tree (`BoardConfig.mk`, `twrp_f41.mk`, `device.mk`, `Android.mk`, `AndroidProducts.mk`, kernel `dtbo`/`dtb` cfgs, `recovery.fstab`, `twrp.flags`, `init.recovery.exynos9611.rc`)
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

## How to build on GitHub Actions

1. Push this repository to a **public** GitHub repository (free unlimited Actions minutes).
2. Open the **Actions** tab on GitHub and enable workflows if prompted.
3. Select **Build TWRP for Galaxy F41** on the left.
4. Click **Run workflow**, choose the kernel branch (`lineage-24.0`, `lineage-23.2`, or `lineage-24.0-KSUN`), and click **Run workflow**.
5. When the job completes, download `recovery.img` and `twrp_f41.tar.md5` directly from the **Releases** tab (or from **Artifacts** → `twrp-f41-recovery` on the run's **Summary** page). Rebuilds automatically reuse a compressed 5 GB `ccache`.

## Notes before flashing

- Flash `twrp_f41.tar.md5` in Odin's **AP** slot with **Auto Reboot** unchecked, then immediately boot into Recovery (**Power + Vol Up**).
- If coming from stock One UI, flash a disabled `vbmeta.img` before or alongside TWRP.
- Internal `/data` decryption (Samsung `libskeymaster4device` / `dm-default-key`) is not included in this minimal tree; sideload/MicroSD/USB-OTG flashing works normally.
