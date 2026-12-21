# Dew Kernel for `dew`

## HyperOS 4.0.8.0 Global, Android 17

On `dew` with `OS4.0.8.0.XBNMIXM`, slot A booted with **GKI 6.6.118, BakaSU v1.0.0 (35341), and SUSFS v2.4.0**. The release includes the kernel ZIP, the matching publisher-signed manager, and an OS4-specific Dew_Recovery image. [HyperOS 4 release](https://github.com/0xra0/Dew_Kernel/releases/tag/v6.6.118-hyperos4-20261221)

The original Dew_Recovery r2 uses the HyperOS 3 platform ramdisk. On this HyperOS 4 build, it omits Xiaomi's `android_arch_task_struct_size=1024` boot argument and supplies a `system_heap` module from a different vendor build. The corrected image uses the HyperOS 4.0.8.0 platform ramdisk and boot arguments with the existing OrangeFox recovery ramdisk. Both OrangeFox and Android booted with that combination. [Install, rollback, and build record](releases/dew-bakasu-hyperos4-20261221/README.md)

The same kernel and corrected recovery also booted **Infinity-X GSI on Android 17** after a clean F2FS format. If OrangeFox reports `Unable to unmap dynamic partitions` before formatting starts, follow the matching procedure in the troubleshooting guide. [GSI boot and format recovery](docs/TROUBLESHOOTING.md#orangefox-aborts-before-formatting-data)

If Wi-Fi is unavailable and Settings hangs on the HyperOS 4 build, check the boot log for `rfkill: exports protected symbol rfkill_alloc`. The optional BakaSU module supplies the matching signed driver at startup. [Wi-Fi fix and installation](docs/WIFI.md)

### Build the HyperOS 4 kernel

```sh
PROFILE=hyperos4 ./build.sh all
```

The HyperOS 4 profile syncs the pinned AOSP manifest and builds a local recovery ZIP. Use the explicit profile when following the latest release. The legacy HyperOS 3 profile remains the default for existing commands. [Build and packaging guide](docs/BUILD.md) · [Troubleshooting](docs/TROUBLESHOOTING.md)

## HyperOS 3 EEA vendor with ProjectInfinity-X Android 16

The earlier **BakaSU + SUSFS v2.3.0 GKI 6.6.118** kernel was tested on slot A with the ProjectInfinity-X Android 16 GSI and unchanged EEA vendor `OS3.0.301.0.WBNEUXM`. Its stock-compatible kernel release is `6.6.118-android15-8-ge56cf6b09cca-ab15511674-4k`. AnyKernel3 updates the active slot's `boot` image.

### Downloads

The [v6.6.118-20261010 release](https://github.com/0xra0/Dew_Kernel/releases/tag/v6.6.118-20261010) contains:

- [BakaSU-dew-GKI6.6.118-SUSFS-AnyKernel3-20261010.zip](https://github.com/0xra0/Dew_Kernel/releases/download/v6.6.118-20261010/BakaSU-dew-GKI6.6.118-SUSFS-AnyKernel3-20261010.zip) — the recovery-flashable kernel tested on the phone.
- [BakaSU-v4.2.0-rc3-dew-local-arm64-v8a.apk](https://github.com/0xra0/Dew_Kernel/releases/download/v6.6.118-20261010/BakaSU-v4.2.0-rc3-dew-local-arm64-v8a.apk) — the matching manager APK. Its local signing certificate is accepted by this kernel.
- [ASSET_SHA256SUMS](https://github.com/0xra0/Dew_Kernel/releases/download/v6.6.118-20261010/ASSET_SHA256SUMS) — SHA-256 hashes for both assets.

Verify downloads with `sha256sum -c ASSET_SHA256SUMS` in the directory containing all three files. The release record at [releases/dew-bakasu-20261010/README.md](releases/dew-bakasu-20261010/README.md) contains source revisions, patches, checksums, validation, and the tested backup path.

### Install on the tested setup

1. Confirm the phone is `dew`, the bootloader is unlocked, Android boots normally, and the vendor is still `OS3.0.301.0.WBNEUXM`. Back up important data. In Android, run `adb shell getprop ro.product.vendor.device`, `adb shell getprop ro.vendor.build.fingerprint`, and `adb reboot bootloader`; in bootloader fastboot, run `fastboot devices` and `fastboot getvar current-slot`. Record the slot.
2. Keep a **known-working image of that phone's active `boot` partition** before changing the kernel, and copy it to your computer. If you already have root or a recovery that can read `boot`, back up the active slot and verify the saved image is nonempty. Alternatively, keep the `boot.img` from the exact firmware currently installed **only if you know that image boots your current setup**. A matching vendor version alone does not prove that the firmware image matches a modified GSI boot setup. The backup in the release record belongs to one tested phone and must not be used as another phone's rollback image. Do not flash if you have no verified rollback image.
3. Boot the working OrangeFox r2 recovery for this phone. Use its **Install** screen to choose the downloaded AnyKernel3 ZIP (or its ADB Sideload screen with `adb sideload BakaSU-dew-GKI6.6.118-SUSFS-AnyKernel3-20261010.zip`). Wait for `Done!` and `Process ended with no errors` before rebooting to System. The ZIP is for recovery, **not** `fastboot flash`, and recovery flashing still changes the active slot's `boot` image.
4. Once Android fully boots, install the matching APK with `adb install -r BakaSU-v4.2.0-rc3-dew-local-arm64-v8a.apk` or Android's package installer. Open BakaSU and confirm it reports **Working**, driver **v4.2.0-rc3 (35222/5)**, and **SUSFS v2.3.0**. If Android fails to boot, restore the saved boot image before trying another package.

Do not use fastbootd for a `boot` or `vendor_boot` rollback. Do not flash the kernel ZIP or the backup image to `vendor_boot`. No userdata wipe is needed to reverse this kernel change.

#### Rollback after a kernel boot loop

Enter **bootloader fastboot** with Power + Volume Down, connect USB, and check `fastboot devices`, `fastboot getvar is-userspace`, and `fastboot getvar current-slot`. Continue only with `is-userspace: no` and the same slot recorded before installation. If that slot was `a`, restore **your own verified, known-working slot-A image**:

```sh
fastboot flash boot_a ./boot_a-known-working.img
fastboot reboot
```

Replace the filename with the actual path to your saved image; the example file is not supplied by this repository. For another slot, use **that phone and slot's own** known-working `boot` image. If the current slot differs from the one recorded before installation, determine why before writing anything. A module-related boot loop may be recoverable through BakaSU module safe mode (press and release Volume Down at least three times after the first boot screen), then remove the offending module.

### Build the HyperOS 3 kernel from source

The HyperOS 3 profile pins the kernel, BakaSU, and AnyKernel3 commits. Its other Android build dependencies come from the named AOSP manifest branch. The release directory stores the exact tracked-source patches and added files for the tested build. [HyperOS 3 build record](releases/dew-bakasu-20261010/)

| Component | Pinned source |
| --- | --- |
| Android GKI/Kleaf | `common-android15-6.6-2026-01`; `kernel/common` commit `3b2ca55a1d9636b971b6110ec760604f12a36af0` |
| BakaSU kernel | `Baka-SU/BakaSU` commit `5b76b884c75f729a220bb317aa4a4fc78f0e0e9c` |
| SUSFS | `gki-android15-6.6` commit `a0f9c59e2243f8a5db955f4ad1686d5e0ad26e1a`; its tested source is captured in `common-added-files.tar.gz` |
| AnyKernel3 | `osm0sis/AnyKernel3` commit `020dfeccf9d7e962a48400fc94d3e451df92eead` plus [packaging/anykernel.sh](packaging/anykernel.sh) |

Use a Linux x86-64 build host with sufficient disk space, `git`, Google's `repo` launcher, `python3`, `tar`, `zip`, `unzip`, and `sha256sum`. Network access is needed for a fresh checkout. [Build environment and commands](docs/BUILD.md)

```sh
git clone https://github.com/0xra0/Dew_Kernel.git
cd Dew_Kernel
repo --version                 # install Google's repo launcher first if absent
PROFILE=hyperos3 ./build.sh prepare
PROFILE=hyperos3 ./build.sh build
PROFILE=hyperos3 ./build.sh package
```

The default work and output directories are `.build/dew-6.6.118/workspace` and `.build/dew-6.6.118/output`. They can be placed on another disk:

```sh
WORKSPACE=/mnt/sata/dew-build/workspace OUTPUT=/mnt/sata/dew-build/output ./build.sh all
```

The script checks the built `Image` for the exact stock-compatible release string before packaging and checks the ZIP archive. The new ZIP is named `BakaSU-dew-GKI6.6.118-SUSFS-AnyKernel3-local.zip`. **A rebuild is a new binary, not the phone-tested release asset**; compare its ABI and test it with a rollback image before using it. Do not flash a raw Kleaf `Image` or a newly generated standalone `boot.img` to this phone.

#### Building the HyperOS 3 manager APK

The released APK is the tested manager. Its source is the same pinned BakaSU revision with [BakaSU-manager.patch](releases/dew-bakasu-20261010/BakaSU-manager.patch). The manager uses Android Gradle, Rust/Cargo, Android SDK/NDK, and a signing key. For an independent build, use a separate checkout and apply the recorded manager patch:

```sh
git clone https://github.com/Baka-SU/BakaSU.git BakaSU-manager
cd BakaSU-manager
git checkout --detach 5b76b884c75f729a220bb317aa4a4fc78f0e0e9c
git apply /path/to/Dew_Kernel/releases/dew-bakasu-20261010/BakaSU-manager.patch
cd manager
# Configure Android SDK/NDK, Rust/Cargo, and your own signing key.
# See sign.example.properties for KEYSTORE_FILE, KEYSTORE_PASSWORD,
# KEY_ALIAS, and KEY_PASSWORD; keep the real values private.
./gradlew assembleRelease
```

Sign with **your own** key. A differently signed APK will not be accepted by the shipped kernel's local-signature entry and may not upgrade the installed package. To use another signing key, rebuild the kernel with its matching manager certificate and install the APK according to Android's package-signature rules. The signing private key is not in this repository.
