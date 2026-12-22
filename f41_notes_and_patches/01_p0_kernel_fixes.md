# Galaxy F41 (SM-F415F) — Batch 1: P0 Critical Kernel & Storage Fixes

These fixes target the external kernel (`kernel/samsung/universal9611`, `4.14.357-Everline-KSU` / `4.14.348-openela-Grass`) and device checks that cannot be applied directly inside `/twrp/device/samsung/f41/`.

---

## P0-1: `pigz` EXT4-fs / Buffer I/O errors on `sda28` (`/cache`) during shutdown
- **Evidence**: Boot 1 (`P2 L1879–L1885`) & Boot 2 (`P3 L1043–L1047`): `EXT4-fs warning (device sda28): ext4_end_bio:325: I/O error 10 writing to inode 25605`.
- **Already applied in TWRP tree**:
  - Added `barrier=1` and `errors=remount-ro` to `/cache` in `twrp/device/samsung/f41/recovery/root/system/etc/recovery.fstab`.
  - Added `on shutdown` → `exec -- /system/bin/sync` in `twrp/device/samsung/f41/recovery/root/init.recovery.exynos9611.rc`.
- **One-time device cleanup** (run in TWRP ADB shell while `/cache` is unmounted):
  ```sh
  umount /cache
  e2fsck -fy /dev/block/by-name/cache
  ```
- **Verify**: Trigger `reboot,download` after saving a recovery log/backup; confirm zero `ext4_end_bio` / `Buffer I/O error` lines on `sda28`.

---

## P0-2: `sda32` (`/data`) F2FS `Magic Mismatch`
- **Evidence**: Boot 1 (`P1 L2167–L2240`) & Boot 2 (`P2 L4899–L4975`): `F2FS-fs (sda32): Magic Mismatch, valid(0xf2f52010) - read(0x7b3a2b28 / 0x77c4ab7f)`.
- **Root cause**: `sda32` is NOT a plain unencrypted F2FS superblock (either encrypted/FBE, EXT4, or unformatted). Do **not** blindly force-format unless you intentionally want to wipe `/data`.
- **Verify actual filesystem header** (read-only, in TWRP ADB shell):
  ```sh
  blkid /dev/block/sda32
  dd if=/dev/block/sda32 bs=4096 count=2 2>/dev/null | xxd | head -n 20
  ```
  - If `blkid` shows `TYPE="ext4"`, update `/data` line in `recovery.fstab` to match.
  - If encrypted F2FS (`SEC_EXT`/FBE), add TWRP crypto blobs (`TW_INCLUDE_CRYPTO`) or run `Format Data` only if migrating ROMs.

---

## P0-3: `rt5665_i2c_probe` 2× `WARNING` stack traces (`invalid GPIO -2`, taints kernel)
- **Evidence**: Boot 3 (`P3 L4690–L4720`), Boot 2 (`P2 L3364`):
  `WARNING: CPU: 4 PID: 1 at drivers/gpio/gpiolib.c:113 gpio_to_desc+0xac/0xbc`
  Call chain: `rt5665_i2c_probe → gpio_to_desc` right after `rt5665_parse_dt: dtv_check gpio value: 0`.
- **Patch (`sound/soc/codecs/rt5665.c`)**:
  Guard every `of_get_named_gpio*()` result with `gpio_is_valid()` before calling `gpio_request*()`, `gpio_direction_*()`, `gpio_set_value*()`, or `gpio_to_irq()` (note: `-ENOENT` is `-2`, which triggers `WARN()` inside `gpio_to_desc()`).
  ```diff
  --- a/sound/soc/codecs/rt5665.c
  +++ b/sound/soc/codecs/rt5665.c
  @@ -1,6 +1,11 @@
   /* In rt5665_i2c_probe() / rt5665_parse_dt() around optional GPIOs (e.g. dtv_check / ldо / jd): */
  -	gpio_set_value(rt5665->pdata.dtv_check_gpio, 0);
  +	if (gpio_is_valid(rt5665->pdata.dtv_check_gpio))
  +		gpio_set_value(rt5665->pdata.dtv_check_gpio, 0);
  
  -	ret = gpio_request_one(rt5665->pdata.some_gpio, GPIOF_OUT_INIT_LOW, "rt5665-gpio");
  +	if (gpio_is_valid(rt5665->pdata.some_gpio)) {
  +		ret = gpio_request_one(rt5665->pdata.some_gpio, GPIOF_OUT_INIT_LOW, "rt5665-gpio");
  +		if (ret)
  +			dev_warn(&i2c->dev, "failed to request gpio %d: %d\n", rt5665->pdata.some_gpio, ret);
  +	}
  ```
- **Verify**: Boot kernel and check `dmesg | grep -E "invalid GPIO|rt5665|Tainted"` — zero `gpiolib.c:113` warnings and no early `W` taint flag.

---

## P0-4: `trace_printk()` DEBUG kernel banner in Boot 3
- **Evidence**: Boot 3 (`P3 L2458`): `** trace_printk() being used. Allocating extra memory. **`
- **Root cause**: A vendor/debug driver or KSU/hook leaves a `trace_printk()` call enabled in a release build (wastes memory and adds overhead on every boot).
- **Fix**:
  1. Locate every caller in your kernel tree:
     ```sh
     grep -rn 'trace_printk(' drivers/ kernel/ arch/arm64/ sound/ fs/ | grep -v 'include/'
     ```
  2. Replace accidental `trace_printk(...)` calls with `pr_debug(...)` or guard behind `#ifdef DEBUG_TRACE`.
  3. In `arch/arm64/configs/exynos9611-f41_defconfig`, disable unnecessary tracing for release builds:
     ```diff
     -# CONFIG_TRACING is not set
     +# CONFIG_TRACING is not set
     +CONFIG_FTRACE=n
     ```
     *(Keep `CONFIG_FTRACE` only if you actively need perfetto/atrace.)*
- **Verify**: Confirm the `** trace_printk() being used **` banner no longer prints at `0.000s`.

---

## P0-5: `ramoops: ecc: 0/0` (single-bit warm-reboot corruption in `last_kmsg`)
- **Evidence**: Boot 3 (`P3 L3042`) & Boot 4 (`P4 L3980`): `ramoops: attached 0x200000@0xf9d10000, ecc: 0/0`.
- **Root cause**: `pstore/ramoops` Reed-Solomon ECC is disabled, so DRAM bit flips across warm resets corrupt `last_kmsg` ASCII text.
- **Fix**:
  1. Enable Reed-Solomon ECC in `arch/arm64/configs/exynos9611-f41_defconfig`:
     ```diff
     +CONFIG_PSTORE_RAM=y
     +CONFIG_REED_SOLOMON=y
     +CONFIG_REED_SOLOMON_ENC8=y
     +CONFIG_REED_SOLOMON_DEC8=y
     ```
  2. In the device tree `log_pstore` / `ramoops` node (`arch/arm64/boot/dts/exynos/exynos9610*.dts*` or `f41*.dts*`):
     ```dts
     ramoops@f9d10000 {
         compatible = "ramoops";
         reg = <0x0 0xf9d10000 0x0 0x200000>;
         record-size = <0x40000>;
         console-size = <0x100000>;
         pmsg-size = <0x40000>;
         ecc-size = <16>;
     };
     ```
     *(Note: matches existing `0x200000@0xf9d10000` reserved-memory region; verify `console-size`/`record-size`/`pmsg-size` sum `<= 0x200000`.)*
- **Verify**: Boot kernel and check `dmesg | grep ramoops` — should report `ecc: 16/0` (or non-zero ECC size) and subsequent `last_kmsg` logs will be clean ASCII.

---

## P0-6: Kernel `WARNING` in `set_task_cpu+0x1b0/0x1d8` during ACPM reboot
- **Evidence**: Boot 3 (`P4 L2748–L2772`):
  `WARNING: CPU: 0 PID: 4601 at kernel/sched/core.c:2005 set_task_cpu+0x1b0/0x1d8`
  Call chain: `sys_reboot → kernel_restart → machine_restart → sec_reboot → exynos_reboot → exynos_acpm_reboot → acpm_enter_wfi → acpm_send_data → acpm_apc_send_data → queue_work_on → __queue_work → wake_up_process → try_to_wake_up → set_task_cpu`.
- **Root cause**: After `SMP: stopping secondary CPUs`, `acpm_apc_send_data()` still calls `queue_work_on()`, waking a kworker during `SYSTEM_RESTART` / atomic context.
- **Patch (`drivers/soc/samsung/acpm/acpm_ipc.c`)**:
  ```diff
  --- a/drivers/soc/samsung/acpm/acpm_ipc.c
  +++ b/drivers/soc/samsung/acpm/acpm_ipc.c
  @@ -1,6 +1,11 @@
   /* In acpm_apc_send_data() before queue_work_on() / wake_up_process(): */
  -	queue_work_on(cpu, ..., &work);
  +	if (unlikely(system_state == SYSTEM_RESTART ||
  +		     system_state == SYSTEM_POWER_OFF ||
  +		     oops_in_progress ||
  +		     !cpu_online(cpu))) {
  +		/* Avoid waking workqueue workers while CPUs are shutting down;
  +		 * rely on the synchronous polling path already used in acpm_enter_wfi(). */
  +		return 0;
  +	}
  +	queue_work_on(cpu, ..., &work);
  ```
  *(Inspect `acpm_enter_wfi()` to confirm the WFI IPC message itself is still written synchronously to the ACPM mailbox/regmap before skipping `queue_work_on()` — only skip the async response/completion workqueue scheduling!)*
- **Verify**: Reboot from both LPM charger mode and normal Android; confirm `SACPM wfi done` appears with **zero** `WARNING: ... set_task_cpu`.
