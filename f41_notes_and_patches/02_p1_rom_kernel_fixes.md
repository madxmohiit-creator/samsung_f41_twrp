# Galaxy F41 (SM-F415F) — Batch 2: P1 Kernel, Init, SELinux & Charger Fixes

Ready-to-apply fixes for external repos (`kernel/samsung/universal9611`, LineageOS `device/samsung/f41`, `vendor/samsung/f41`).

---

## P1-7: `dsim0 underrun irq occurs` ×20 consecutive frames in LPM charger
- **Evidence**: Boot 3 (`P4 L2145–L2201`, reboot dump `L2582–L2628`): 20 underruns at ~16.7 ms cadence even at max clocks `MIF(2093000), INT(667000), DISP(533000)` with `DECON0: bw(0 0), disp(0 0), p(0)`.
- **Fix (`drivers/video/fbdev/exynos/dpu20/decon_core.c`)**:
  1. When `dsim0` reports PHY already enabled from S-Boot (`skip DSIM link/DPHY init`), initialize a valid default DECON bandwidth/PM-QoS entry before the first LPM charger frame commit (avoid `bw(0 0), disp(0 0), p(0)`).
  2. Check command-mode TE signal polarity / frame trigger window in `ea8076` panel driver (`decon_board_ea8076`).
- **Verify**: Enter LPM charger, reboot, confirm `decon_abd_reboot_notifier` reports `0` underruns.

---

## P1-8: ARM64 boot protocol violation warning (Boot 4 `openela-Grass` only)
- **Evidence**: Boot 4 (`P4 L3467–L3470`): `WARNING: x0-x2 nonzero in violation of boot protocol: x1: 0, x2: 0, x3: 0x80080000`.
- **Fix**:
  - Compare `arch/arm64/kernel/head.S` between `4.14.348-openela-Grass` and `4.14.357-Everline-KSU` (Boot 3 didn't trigger this).
  - Verify S-Boot passes valid DTB pointer in `x0` and apply the matching `head.S` check/quirk from `4.14.357-Everline-KSU`.

---

## P1-9: `dyn_sync_init: failed to register lcd callback` (Boot 4 `openela-Grass`)
- **Evidence**: Boot 4 (`P4 L3960`): `dyn_sync_init: failed to register lcd callback`.
- **Fix**:
  - Disable unused recovery dynamic fsync in TWRP kernel defconfig:
    ```diff
    -# CONFIG_DYNAMIC_FSYNC is not set
    +CONFIG_DYNAMIC_FSYNC=n
    ```
  - Or update `fs/dyn_sync_cntrl.c` to register with `fb_register_client()` instead of a missing Samsung LCD notifier API.

---

## P1-10: `/metadata` (`sda24`) ext4 maintenance & missing `e2fsck`/`tune2fs`
- **Evidence**: Boot 3 (`P4 L726–L731`): `maximal mount count reached`, missing `/system/bin/e2fsck`, missing `/system/bin/tune2fs`, `Failed to copy /avb into /metadata/gsi/dsu/avb/`.
- **Fix**:
  1. In LineageOS `device/samsung/f41/device.mk`:
     ```makefile
     PRODUCT_PACKAGES += \
         e2fsck \
         tune2fs
     ```
     *(Or ensure `e2fsck.static` / first-stage ramdisk tools are included if `check` runs in first-stage init.)*
  2. One-time cleanup from TWRP ADB shell (unmounted):
     ```sh
     umount /metadata
     e2fsck -fy /dev/block/by-name/metadata
     tune2fs -O metadata_csum /dev/block/by-name/metadata   # optional if kernel/ROM supports it
     ```

---

## P1-11: Missing `init` / `ueventd` `.rc` files + `init.baseband.rc` & `ueventd.rc` errors
- **Evidence**: Boot 3 (`P4 L839–L841`, `L976–L1012`, `L1189–L1190`).
- **Fixes**:
  1. Remove dead imports or supply empty stubs for missing:
     - `/init.exynos9611.rc`
     - `/vendor/etc/init/hw/init.exynos9611.rc`
     - `init.gps.rc`
     - `/odm/etc/init`
     - `/odm/etc/ueventd.rc`
  2. In `vendor/samsung/f41/.../init.baseband.rc` lines 19, 23, 27, 31:
     - Replace `on property:ril.clatd.v4-rmnet0=*` (unexported `radio_prop` trigger) with exported property or remove dead Android 9/10 clatd triggers (Android 12+ manages clatd in `netd`/tethering APEX).
  3. On device inspect `/vendor/etc/ueventd.rc` lines 180 (`invalid gid 'bridge_rw'`) and 229 (`/sys/` entry must have 5 or 6 columns):
     ```sh
     adb shell sed -n '178,183p;226,232p' /vendor/etc/ueventd.rc
     ```
     Fix the gid name (e.g. `system`/`net_raw` or remove stale entry) and column count.

---

## P1-12: SELinux AVC denials (Enforcing!)
- **Evidence**: Boot 3 (`P4 L793–L794`, `L2034–L2041`, `L2056–L2060`, `L2113–L2122`, `L2215–L2535`).
- **Targeted `sepolicy/vendor/` fixes** (do NOT allow blanket `default_prop` reads!):
  1. Remove disallowed property sets from `vendor/build.prop` (`ro.apk_verity.mode`, `fs_mgr.overlayfs.prefer_cache_backing_storage`) — move to `system`/`product` prop if actually required.
  2. For `charger_vendor` repeating every ~1 s `{ read }` on `u:object_r:default_prop:s0`:
     - Identify the exact property name via `adb shell dmesg | grep -B1 'charger_vendor'`.
     - Create a dedicated vendor property label in `property.te` / `property_contexts` and grant `get_prop(charger_vendor, vendor_charger_prop)` instead of opening `default_prop`.
  3. For `/proc/last_kmsg` denials (`init` & `charger_vendor`):
     - If not needed in charger mode, ignore/disable the lookup in Samsung health HAL; otherwise add `allow charger_vendor proc_last_kmsg:file { getattr read };` only if policy allows (`neverallow` check applies on user builds).

---

## P1-13: LPM Charger / `HealthLoop` failures
- **Evidence**: Boot 3 (`P4 L2090–L2105`, `L2198`, `L2203`):
  - `Failed to load BPF program /sys/fs/bpf/vendor/prog_filterPowerSupplyEvents_skfilter_power_supply: No such file or directory`
  - `wakealarm_init: timerfd_create failed`
  - `Failed to lookup glob /sys/devices/platform/scdc/custom_dev_stat* -3`
  - `charger: No system font, screen fallback text not available`
  - 12× `healthd: ...Path not found`
- **Fixes**:
  1. Ensure `CONFIG_BPF_SYSCALL=y` and `CONFIG_CGROUP_BPF=y` in kernel defconfig and verify `prog_filterPowerSupplyEvents_skfilter_power_supply.o` is packaged in `/vendor/etc/bpf/` (or guard in `android.hardware.health-service.samsung`).
  2. Enable `CONFIG_TIMERFD=y` in kernel and ensure `capabilities WAKE_ALARM` is set in the charger `.rc` service definition.
  3. Include charger font asset under `/vendor/res/images/charger/` (or copy from AOSP `system/core/healthd/images`) to fix missing fallback text.
  4. Clear unused sysfs path strings (`BatteryCycleCountPath`, `batteryStateOfHealthPath`, etc.) in the Samsung health HAL XML/config and remove the dead `scdc/custom_dev_stat*` glob.
