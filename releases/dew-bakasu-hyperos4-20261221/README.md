# Dew kernel and recovery for HyperOS 4.0.8.0 Global

This release was tested on `dew`, slot A, with `OS4.0.8.0.XBNMIXM` and Android 17. The kernel reports `6.6.118-android15-8-gc4127a25dcf3-ab15863337-4k` and includes BakaSU v1.0.0 (35341) and SUSFS v2.4.0. Android reached `sys.boot_completed=1`, the affected vendor modules loaded, and the manager reported working root and SUSFS. OrangeFox R12.0 also booted. [Release downloads](https://github.com/0xra0/Dew_Kernel/releases/tag/v6.6.118-hyperos4-20261221)

## What caused the bootloop

The original Dew_Recovery r2 was built around the HyperOS 3 EEA vendor. When used with this HyperOS 4 firmware, its `vendor_boot` omitted `android_arch_task_struct_size=1024`. Android GKI allocated 4,800 bytes per task, and Xiaomi's `os_cpu_qi` tried to read the unallocated vendor extension in `is_qos_task`. The boot log also showed three module-version failures for `mtk_dma_buf_set_name`, `dma_buf_get_gid`, and `mtk_dma_heap_config_parse`. The r2 platform ramdisk's `system_heap.ko` exported different CRCs from those expected by `ged`, `mali_mgm_mt6768_r49`, and `mtk_sec_heap`. [Original Dew_Recovery r2](https://github.com/0xra0/Dew_Recovery/releases/tag/r2-20261010)

The corrected `vendor_boot` pairs the stock `OS4.0.8.0.XBNMIXM` platform ramdisk, DTB, and vendor command line with the original r2 OrangeFox recovery ramdisk. The stock command line restores the 1,024-byte extension, and the stock `system_heap.ko` matches all three consumers. On the phone the task allocation measured 5,824 bytes and `os_cpu_qi`, `ged`, `mali_mgm_mt6768_r49`, and `mtk_sec_heap` were live after Android booted with the existing custom kernel.

## Install on the tested firmware

Download the three assets and `ASSET_SHA256SUMS` from the release. Run `sha256sum -c ASSET_SHA256SUMS` in the download directory before flashing. [Release downloads](https://github.com/0xra0/Dew_Kernel/releases/tag/v6.6.118-hyperos4-20261221)

1. Confirm `dew`, exact firmware `OS4.0.8.0.XBNMIXM`, an unlocked bootloader, and slot A. Keep known-working `boot_a` and `vendor_boot_a` images for this firmware on your computer. From Android, `adb shell getprop ro.build.version.incremental` reports the installed build. From bootloader fastboot, check `fastboot getvar product`, `fastboot getvar is-userspace`, and `fastboot getvar current-slot`. The tested values were `dew`, `no`, and `a`.
2. If using Dew_Recovery on this HyperOS 4 build, install the corrected `vendor_boot` image before booting the custom kernel. Run these commands in bootloader fastboot:

   ```sh
   fastboot flash vendor_boot_a OrangeFox-dew-OS4.0.8.0-XBNMIXM-vendor_boot.img
   fastboot reboot recovery
   ```

3. In OrangeFox, install `BakaSU-dew-GKI6.6.118-stockKMI-v1.0.0-SUSFS2.4.0-AnyKernel3.zip` using **Install** or **ADB Sideload**. The ZIP targets the active slot's `boot` image. If the matching kernel ZIP is already installed, reboot to System after correcting `vendor_boot`.
4. After Android has completed booting, install `BakaSU_v1.0.0_35341-arm64-v8a-release.apk` and open BakaSU to check root and SUSFS. This is the stable manager signed by the upstream publisher. If Android reports a signing conflict with an older locally signed manager, Android requires removing that package before installing the publisher-signed one. Export any app data you need before removing it. [Upstream manager release](https://github.com/Baka-SU/BakaSU/releases/tag/v1.0.0)

## Rollback

If Android fails to boot, return to bootloader fastboot and confirm slot A. Restore the matching known-working images for whichever partitions you changed. For both partitions, use your own verified files in the following commands:

```sh
fastboot flash boot_a ./boot_a-known-working.img
fastboot flash vendor_boot_a ./vendor_boot_a-known-working.img
fastboot reboot
```

The tested device used slot A and the exact Global firmware above. Other slots, firmware variants, recovery decryption, and OTA behavior are unverified.

## Source and recovery build record

| Component | Recorded source |
| --- | --- |
| AOSP GKI | `kernel/common` at `c4127a25dcf3c8923daffa62632816f6acf0e135` with [common.patch](common.patch) and [common-added-files.tar.gz](common-added-files.tar.gz) |
| Kleaf and toolchain | [Pinned AOSP manifest](aosp-manifest.xml), Android Clang `18.0.0` (`r510928`) |
| BakaSU | `Baka-SU/BakaSU` tag `v1.0.0`, commit `5a0e8dd6cbfe62690d8060a3c3e98d35fe686eac` |
| SUSFS | v2.4.0 from `gki-android15-6.6` at `a47714da8a63b7ab445b0421daf3295cc2abe2d4`, captured in the kernel patch and archive |
| AnyKernel3 | `osm0sis/AnyKernel3` at `020dfeccf9d7e962a48400fc94d3e451df92eead` with the [packaged installer](anykernel.sh) |

The archive contains the stock-based `arch/arm64/configs/stock-bakasu.config` and the `common/drivers/kernelsu` symlink. Apply the tracked patch and extract the archive into the pinned `common` checkout with `KernelSU` beside it at the revision above. From the AOSP workspace root, build the same target:

```sh
PATH="$PWD/.repo/repo:$PATH" tools/bazel build --config=fast --config=stamp \
  --lto=thin --defconfig_fragment=//common:arch/arm64/configs/stock-bakasu.config \
  //common:kernel_aarch64_dist
```

Package the resulting `Image` with the pinned AnyKernel3 tree and the release installer. On the current repository branch, `PROFILE=hyperos4 ./build.sh all` performs the source sync, build, and packaging steps. Any newly built binary needs its own device validation. [Current build guide](../../docs/BUILD.md)

The recovery fix was a repack using Android boot header v4. The stock image supplies the header settings, platform fragment (type 1), and DTB. Dew_Recovery r2 supplies the fragment named `recovery` (type 2). The two input images were:

| Input | SHA-256 |
| --- | --- |
| `vendor_boot.img` from Global `OS4.0.8.0.XBNMIXM` | `de90956342aca4d00d194d8aa756a87210a22feaa595fdf679679b99700274b4` |
| `OrangeFox-dew-minimal-r2-EXPERIMENTAL-vendor_boot.img` | `5930b9cdb30d790cb57a66cee3770c51721f7eaf1d99bca98f990f8c4b564aae` |

The release image was unpacked again to compare each fragment byte-for-byte against its source. The image hash was also checked against the flashed `vendor_boot_a` partition before testing Android. [Release asset checksums](ASSET_SHA256SUMS)

## Infinity-X GSI follow-up

Infinity-X GSI build `1797585685` on Android 17 booted with this kernel and corrected recovery. OrangeFox initially aborted **Format Data** on stale dynamic partition aliases. After clearing the dangling aliases and retrying the built-in formatter, recovery mounted the fresh F2FS filesystem. Android then reported `sys.boot_completed=1` and mounted `/data` through its device-mapper device. [Troubleshooting and recovery procedure](../../docs/TROUBLESHOOTING.md#orangefox-aborts-before-formatting-data)

The optional `Dew-signed-WiFi-OS4.0.8.0-v1.0.0.zip` fixes the separate Wi-Fi startup failure seen on that setup. Install it from BakaSU Manager. The ZIP and its checksum are release assets. [Wi-Fi fix](../../docs/WIFI.md) · [Wi-Fi SHA-256](WIFI_SHA256SUMS)
