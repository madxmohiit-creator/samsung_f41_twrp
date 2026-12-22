# Galaxy F41 (SM-F415F) — Batch 3: P2–P4 Driver, DT & Cleanup Fixes

Fixes covering the remaining medium, small, and cosmetic items across Parts 1–4.

---

## P2 — Medium (Driver / DT / Vendor Init)

### 1. Read-only / Invalid `init` commands (`P4 L1951–L2045`)
- **In `vendor/etc/init/init.exynos9611.rc`**:
  - Remove `mkdir /persist 0771 system system`, `mkdir /storage/sdcard`, `mkdir /storage/usb1`, `mkdir /storage/usb2` (`Read-only file system`).
  - Remove duplicate `symlink /data/app /factory` (`File exists`).
  - Remove `write /sys/block/sda/queue/iosched/slice_idle 0` (`Permission denied` / unsupported scheduler knob).
- **In `init.rc` / `device.mk`**:
  - Drop or guard the 6 failing `write /dev/blkio/...` lines (`Permission denied`) unless `CONFIG_BLK_CGROUP=y` & `CONFIG_IOSCHED_BFQ=y` are enabled in kernel.
  - Guard `write /sys/class/leds/vibrator/trigger transient` (requires `CONFIG_LEDS_TRIGGER_TRANSIENT=y`).
  - Set or remove `exec_start init_dev_config` (`ro.vendor.init_dev_config.path` unset).

### 2. USB / MUIC / Type-C duplicates & missing DT (`P4 L97`, `L204–L226`, `L1893–L1900`)
- Add `static bool initialized;` guard to:
  - `manager_notifier_init()` (`type-c manager`)
  - `ccic_notifier_init()` (called ×4)
  - `register_usblog_proc()` (`usb_notify`)
- Remove unused `usb_redriver` DT parsing if F41 is USB 2.0-only (`usb30_redriver_en`, `hs_vdd`, `ss_vdd`, `dp_vdd`).
- Add `np_muic` subnode check / verify SM5713 MUIC DT node (`ret[-22]`).
- `sm5713_set_vconn_source` & `ufp_vdm_get_svids_nak` / `cpids_nak` are benign unless OTG/DP accessories fail.

### 3. Unused `s2mu106` & camera DT gaps (`P4 L274`, `L287`, `L559`, `L637`, `L648`)
- Disable unused `s2mu106` drivers in `exynos9611-f41_defconfig` (confirm hardware IC first for haptic!):
  ```diff
  +CONFIG_LEDS_S2MU106=n
  +CONFIG_FUELGAUGE_S2MU106=n
  +CONFIG_FIMC_IS_SENSOR_FLASH_S2MU106=n
  ```
- Audit `s2mu106_haptic_init` (`L559`) and confirm F41 haptic IC.
- In F41 camera DT (`gc5035`, `4ha@5A`): add missing `bayer_order`, `flash_first_gpio`, `flash_second_gpio`, `gpio_cam_core_en`, `gpio_camio_1p8_en` if normal-boot camera logs failures.

### 4. Grip sensor `a96t3x6` probe failure (from P1–P3, item #6)
- `vtouch_2.8v` dummy regulator, I2C `-6`, FW update fail ×5 (adds ~1.14 s boot delay).
- Either bind the real `vtouch_2.8v` regulator + I2C node in F41 DT if the grip sensor exists on your board variant, or disable `CONFIG_SENSORS_A96T3X6` if unpopulated.

### 5. `mali` G3D DT gaps (both kernels, Boot 4 `r30p1-01bet0`, `P4 L4050–L4074`)
- Add missing G3D DT properties (`cpu_cl_pmqos_table_size`, `gpu_heavy_compute_cpu0_min_clock`, `gpu_heavy_compute_vk_cpu0_min_clock`, `gpu_weight_table_idx_0`), priority control manager, memory group manager, and OPP table if DVFS scaling or Vulkan boost needs tuning.

### 6. `argos_probe` `-22` & `samsung-abox` remaining warnings (items #8, #9)
- `calliope_sram.bin` **confirmed working** in Boot 4/Part 4 (`3.952–3.981s`, `Calliope is ready to sing`).
- Remaining: fix `argos` DT properties (fixes cascading `modem_probe: failed to initialize argos_notifier(-19)`), `samsung-abox` `Couldn't get pins (-19)`, `abox_iommu_map: no virtual address`, and 7 `ASoC: unknown pin` entries.

### 7. `exynos-ufs` DT regulators (`P4 L4317–L4322`)
- Optional: add `ufs-phy-iso`, `vdd-hba-supply`, and `vccq-supply` bindings in `exynos9611-f41` DT (driver safely assumes enabled today; S-Boot UFS passes).

### 8. `sm5713` FG `iocv_error_count` & `sec_bat_get_battery_info` (items #14–#15, `P4 L479`, `L1226`, `L1270`, `L1596`, `L1767`, `L2351`)
- Check `sec_bat_get_battery_info: Fail to set psy ((null))` — guard NULL power supply name in `drivers/battery_v2/sec_battery.c` before `power_supply_get_by_name()`.
- Verify battery profile DT matches F41 (`fc=5580000`, `capacity_max=990`).

### 9. SELinux unknown policy caps (`P4 L778`) & `mcu_ipc` affinity (`P4 L4109–L4110`)
- Align `POLICYVERS` / sepolicy caps with kernel 4.14 (unknown caps 10 & 12 are harmlessly skipped if enforcing works).
- Add missing IRQ affinity mask in `mcu_ipc 11a00000` DT node if modem IPC tuning is desired.

### 10. Duplicate `/i2c@13840000/sm5713-fled@49` (item #17, Boot 4 `P4 L3715`)
- **Needs kernel DT source:** Search `arch/arm64/boot/dts/exynos/` for `sm5713-fled@49` and remove the duplicate I2C subnode so `i2c i2c-1: Failed to create I2C device` stops.

### 11. `fimc_is_sensor4` probe `-22` & camera module skips (item #18)
- **Needs kernel DT/driver source:** Verify `fimc_is_sensor4` matches F41's actual rear/front sensor array (remove unused sensor4 node if absent on SM-F415F) and supply `sensor_module_type` if required by vendor HAL.

### 12. `gdc` / `scaler` DT gaps (item #19)
- **Needs kernel DT source:** Add missing optional clock/power/DT props for `gdc` and `scaler` nodes only if video/camera scaling fails in normal Android boot.

### 13. `dwc3` `usb-pm-qos` `-22` & dummy supplies (item #21)
- **Needs kernel DT source:** Add valid `usb-pm-qos` table values and supply regulators in `13200000.dwc3` DT node.

### 14. Modem / GNSS DT warnings (item #23, Boot 4 `P4 L4205–L4219`)
- **Needs kernel DT source:** Check `cp_rst_n`, packet log config, `gnssctl`, and `gnss_pdata` (`vdd_sensor_2p85` using dummy regulator).

### 15. `exynos-tmu G3D` DT params & `debugfs` entries (items #24, #26)
- **Needs kernel DT/driver source:** Fill missing G3D thermal-zone params in DT; check remaining `debugfs` create failures (Boot 4 `IOVMM` already succeeded at `P4 L3595`).

### 16. `exynos_set_debug_mem` EL3 reject & STUI callback warning (items #25, #27)
- **Cannot fix in kernel (firmware/TEE policy):** `exynos_set_debug_mem` is rejected by EL3/S-Boot secure monitor on production `SHIP` devices (`L4426`). STUI callback warning is harmless unless using Trusted UI payment/DRM features.

### 17. TWRP `healthd` every-2 s spam (item #11, `P2 L1–L141`, `P3 L2–L267`)
- **Needs TWRP/recovery healthd binary source (`system/core/healthd` or kernel `power_supply`):** `Unknown power supply type 'OTG'` and `'POWER_SHARING'`, plus `BatteryCycleCountPath` / `batteryCapacityLevelPath` not found. Fix by either mapping/hiding Samsung's custom `OTG`/`POWER_SHARING` types in `healthd` or silencing optional sysfs path lookups in recovery healthd.

### 18. Boot 4 `pinctrl` / `Coresight` / `s3c64xx-spi` / `dwmmc2` DT warnings
- `samsung-pinctrl 11c20000.pinctrl: Irq number for muxed EINTs not found` (`P4 L3608`) — **Needs kernel DT source:** add missing interrupt entry or verify unused on Exynos9611.
- `[Exynos Coresight] Failed Get DT(-5)` (`P4 L3624`) — **Needs kernel DT/defconfig:** disable unused `CONFIG_CORESIGHT` / `EXYNOS_CORESIGHT` in production builds if not debugging JTAG/ETM.
- `s3c64xx-spi 13910000.spi: Couldn't get pinctrl` & `spi clkoff-time is empty` (`P4 L3670–L3671`) — **Needs kernel DT source:** add `pinctrl-names`/`pinctrl-0` and `clkoff-time` property if SPI peripheral is used.
- `decon_board: panel_lut ddi_recommend_init: panel_lut property does not exist so skip` (`P4 L3591`) — **Needs kernel DT source (optional):** benign fallback when single-panel LUT is omitted.
- `dwmmc_exynos 13550000.dwmmc2`: `'num-slots'` & `'disable-wp'` deprecated (`P3 L4131`, `L4137`) — **Needs kernel DT source:** remove deprecated `num-slots` and `disable-wp` from `dwmmc2` node.

---

## P3 — Small / Deprecation Warnings (Safe to Fix Last or Leave)

- Remove `memory_recursiveprot` from `cgroups.json` / `task_profiles.json` (`P4 L1017`, `L1127`, `L1986`, `L1990`).
- Replace `writepid /dev/cpuset/foreground/tasks` with `task_profiles ProcessCapacityHigh` in `vendor.drm-widevine-hal` `.rc` (`P4 L953`).
- Add explicit `user root` (or remove stale `dhcpcd_*` / `iprenew_*` entries) for `fuse_sdcard`, `fuse_usb1`, `fuse_usb2`, `dhcpcd_*`, `iprenew_*` (`P4 L981–L988`).
- Convert `hwmon_device_register()` → `hwmon_device_register_with_info()` in `sec_thermistor` (`P4 L124`, `L464`).
- Audit `/decon_board_ea8076` DT for empty `unknown id` node (`P4 L2459`).
- Disable unused `sec_nfc` driver (`nfc not support model : 0`, `P4 L4315`) if F41 variant has no NFC.
- Add stub `early_param("sales_code", ...)` to quiet `Malformed early option 'sales_code'` in `openela-Grass` (`P4 L3432`).
- Enable `CONFIG_PSTORE_CONSOLE=y` if you want `/sys/fs/pstore/console-ramoops-0` populated (`P4 L2054–L2055`).
- Ignore (explicitly skipped — benign 4.14-vs-newer-Android or LPM notices):
  - `/lib/modules` missing (monolithic kernel with no loadable `.ko` modules).
  - `/proc/bootconfig` missing (Linux 5.x+ feature, not present in 4.14).
  - `EVIOCSMASK not supported` (Linux 4.14 input ioctl limitation).
  - `cutils-trace` trace file missing (normal before `tracefs` mount / in charger mode).
  - `CPU features: SYS_ID_AA64MMFR0_EL1` variation (hardware big.LITTLE A53 + A73 asymmetry).
  - `exynos-mipi-phy` init/sysreg flags (intentional Exynos9611 platform config).
  - `mms_ts` `lpm 1` (touch intentionally skips probe in LPM charger mode).
  - `fps_etspi` `type: unknown` in LPM (fingerprint LDO is powered off in charger mode).
  - `traced_probes already running` (harmless duplicate init start).
  - `Warning: unable to open an initial console` (expected with `console=ram`).
  - `sec_log buffer is full` (normal ring-buffer wrap on reboot).
  - TWRP early init `Could not get canonical path for /metadata/ota/rollback-indicator` & `/metadata/gsi`, `Unable to read /init.recovery.mksh.rc`, `/odm/etc/init`, `/product/etc/init` (expected before partitions mount in recovery).

---

## P4 — Very Small / Cosmetic (Explicitly Skipped — Why)

- `init: Overriding previous property` (`ro.build.description`, `ro.control_privapp_permissions`, ringtone `Orion.ogg`) — intentional LineageOS overlay overrides.
- `apexd-bootstrap: /odm/apex`, `/vendor/apex`, `/product/apex do not exist` — normal when those partitions carry no APEX packages.
- `vendor overlay: vndk version not defined` — harmless unless using VNDK overlays (set `ro.vndk.version` if needed).
- `sec_bat_parse_dt` empty optional wireless/sub-battery props (`wc_*`, `sub_bat_*`, `slave_*`, `tx_*`, `ttf_*`, `wpc_en`) — Galaxy F41 has no wireless charging or dual battery.
- Clean S-Boot platform notices (`SSS_CPU_DEBUG_DISABLE`, `MST`, `Secure camera`, `pmic_get_sub_val`, `MRSTB`, `ucs`/`afw`, `retouch_auto_comment`, `cal_hash_lock`) — **cannot edit** (closed-source Samsung S-Boot 4.0 binary).
- AVB / unlocked bootloader warnings (`OK_NOT_SIGNED`, `Footer magic is incorrect`, `SEAndroid MAGIC failure`) — **expected** when running unsigned custom recovery/VBMETA on an unlocked bootloader.
- Shutdown teardown notices (`ree_time -19`, `TZDEV exit_tzdev`, `ufs-srpmb -19`) — normal shutdown ordering when services stop.
