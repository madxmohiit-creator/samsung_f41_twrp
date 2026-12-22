# Galaxy F41 (`SM-F415F`) — TWRP 12.1 Cloud Build

This repository includes a standalone **TWRP 12.1** device tree for the **Samsung Galaxy F41 (`f41` / `SM-F415F`)** based on [Parbindar7](https://github.com/Parbindar7)'s Exynos 9611 repositories, plus a **GitHub Actions** workflow that compiles `recovery.img` and packs an Odin-flashable `twrp_f41.tar.md5`.

## Repository layout

- `.github/workflows/build.yml` — GitHub Actions workflow (`ubuntu-22.04`)
- `twrp/device/samsung/f41/` — Complete TWRP 12.1 device tree (`BoardConfig.mk`, `twrp_f41.mk`, `device.mk`, `Android.mk`, `AndroidProducts.mk`, kernel `dtbo`/`dtb` cfgs, `recovery.fstab`, `twrp.flags`, `init.recovery.exynos9611.rc`)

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
