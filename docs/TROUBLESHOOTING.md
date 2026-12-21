# Troubleshoot builds, recovery, and first boot

## Identify the failure stage

| Symptom | What to check |
| --- | --- |
| Repo or Kleaf fails before an `Image` is produced | Build profile, checkout revisions, and the first build error |
| Recovery installs the ZIP, then the phone restarts within seconds | Previous boot log, vendor firmware, and active `vendor_boot` |
| OrangeFox says `Unable to unmap dynamic partitions` | Whether `/tmp/recovery.log` shows the failure before `make_f2fs` |
| New GSI stays at its boot animation | Whether the GSI needs a clean userdata format and whether the previous boot logged a kernel crash |
| Android boots but BakaSU shows no root | Manager package, version, and signing certificate |
| Wi-Fi cannot turn on and Settings hangs | Whether the kernel rejected `rfkill.ko` in the early boot log |

## Build fails before packaging

- **Wrong pinned checkout or patch does not apply.** Check `git -C "$WORKSPACE/common" rev-parse HEAD` and `git -C "$WORKSPACE/KernelSU" rev-parse HEAD`. Use a clean, separate workspace for the other profile. Keep local source edits and review the error before retrying. [Build profiles](BUILD.md)
- **Repo sync interrupted or build tools are missing.** Check networking and free space. From the matching workspace rerun `repo sync -c --no-tags --fail-fast -j4`, then rerun `build.sh prepare` for that profile. Lower parallelism if the host is under memory or I/O pressure.
- **Kleaf reports a config value mismatch.** Inspect the first error in `build.log` and compare the requested fragment with the generated `.config`. A stock `# CONFIG_FOO is not set` line and a later `CONFIG_FOO=y` assignment in the same fragment can make validation fail. Match the release fragment before making changes. [Config inputs](../configs/README.md)
- **ZRAM, zsmalloc, or a module list fails.** HyperOS 4 uses `CONFIG_ZRAM=m` and `CONFIG_ZSMALLOC=m`. Preserve the matching module list and version checks. Turning both into built-ins was tried during diagnosis and did not resolve the bootloop.
- **`Image kernel release does not match`.** Give `package` an image built for the selected profile. Renaming a file does not change its kernel release or its ABI.

## HyperOS 4 restarts a few seconds into boot

After returning to recovery, locate the previous boot's logs with `adb shell ls /sys/fs/pstore`. If `console-ramoops-0` exists, save it locally with `adb pull /sys/fs/pstore/console-ramoops-0` and inspect the first `Oops`, `Kernel panic`, or module errors. A passing ZIP install or matching `uname -r` alone is insufficient to establish a successful boot.

The reproduced failure on `OS4.0.8.0.XBNMIXM` showed `is_qos_task` in `os_cpu_qi`, along with version errors for `mtk_dma_buf_set_name`, `dma_buf_get_gid`, and `mtk_dma_heap_config_parse`. The old Dew_Recovery r2 `vendor_boot` lacked `android_arch_task_struct_size=1024` and carried `system_heap.ko` from a different firmware. Use the corrected, firmware-matched `vendor_boot` from the release. The fixed image retains the OrangeFox ramdisk and replaces the incompatible platform inputs. [Fix and install steps](../releases/dew-bakasu-hyperos4-20261221/README.md)

## OrangeFox aborts before formatting data

This case was reproduced after flashing Infinity-X GSI on the tested `dew` slot-A setup. The recovery log contained `Unmap_Super_Devices`, then `removing dynamic partition: vendor` and `Unable to unmap dynamic partitions`. It stopped before the `mkfs_f2fs command` line. OrangeFox had already removed the actual slot-A mappings, leaving aliases such as `/dev/block/mapper/vendor` pointing to a missing `vendor_a` target.

**Formatting data erases apps, settings, and files in internal storage.** Use the following procedure only when a fresh userdata format is intended and you have saved anything you need. It addresses the specific stale-alias failure above. If the log shows a different formatter or storage error, stop and inspect that error before proceeding.

1. Confirm `adb devices` shows the intended phone in recovery. Check `adb shell getprop ro.product.device` for `dew` and `adb shell getprop ro.boot.slot_suffix` for `_a`.
2. Run the normal **Format Data** operation once. If it fails with the exact unmap error, inspect `adb shell 'dmctl list devices; ls -l /dev/block/mapper'` and `adb shell 'tail -100 /tmp/recovery.log'`. Check that the slot-A targets in question have already been removed.
3. In `adb shell`, remove only the known dangling slot-A aliases. Then retry OrangeFox's built-in formatter:

   ```sh
   test "$(getprop ro.product.device)" = dew || exit 1
   test "$(getprop ro.bootmode)" = recovery || exit 1
   test "$(getprop ro.boot.slot_suffix)" = _a || exit 1

   for name in vendor vendor_dlkm system system_ext system_dlkm product odm_dlkm mi_ext; do
       alias_path=/dev/block/mapper/$name
       if [ -L "$alias_path" ] && [ ! -e "$alias_path" ] &&
           [ "$(readlink "$alias_path")" = "/dev/block/mapper/${name}_a" ]; then
           unlink "$alias_path" || exit 1
       fi
   done

   twrp format data
   ```

4. Look for `Info: format successful` in `/tmp/recovery.log`. OrangeFox reported `Done processing script file` even on the failed attempt. Check `adb shell 'grep " /data f2fs " /proc/mounts'` for a fresh F2FS mount. Reboot into Android and let the first boot finish.

   ```sh
   adb shell 'getprop sys.boot_completed; getprop init.svc.bootanim; grep " /data f2fs " /proc/mounts'
   ```

On the tested Infinity-X GSI, Android reported `1` for boot completion, `stopped` for the boot animation, and a mounted F2FS `/data` after the format. A fresh GSI may require finishing setup and re-enabling USB debugging before ADB can report these values.

The cleanup removes temporary device links under `/dev`. A permanent fix for the **Format Data** screen would require fixing OrangeFox's dynamic partition cleanup and validating a rebuilt recovery ramdisk. The published HyperOS 4 repack fixes the vendor boot compatibility issue described above. [Dew_Recovery source build notes](https://github.com/0xra0/Dew_Recovery/blob/main/BUILD-NOTES.md)

## BakaSU Manager does not show root or SUSFS

For the HyperOS 4 release, use BakaSU Manager v1.0.0 (35341) for arm64. A locally built APK using the debug signing key has a different certificate. If Android rejects an update because the installed package has another signing key, use a matching package or export what you need before removing the older manager. A beta update prompt for build `35348` does not require a kernel change. [Verified manager download](https://github.com/0xra0/Dew_Kernel/releases/tag/v6.6.118-hyperos4-20261221)

## Wi-Fi cannot turn on and Settings hangs

On the tested Infinity-X GSI, the early boot log showed `rfkill: exports protected symbol rfkill_alloc`, followed by unresolved `cfg80211` symbols in `wlan_drv_gen4m_6768`. The custom kernel rejected the stock `rfkill` module's signing key for its protected GKI exports. Android's Wi-Fi service then timed out while Settings was waiting for it. The matching signed driver and its dependency must load before the vendor WLAN startup. [Wi-Fi diagnosis, module install, and rollback](WIFI.md)
