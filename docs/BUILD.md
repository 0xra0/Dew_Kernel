# Build GKI 6.6.118 for dew

Choose a profile based on the phone's **vendor firmware**. A GSI can change the system build and `ro.product.device` while keeping the underlying vendor firmware. Check `adb shell getprop ro.vendor.build.version.incremental` and `adb shell getprop ro.product.vendor.device` in Android. Confirm `dew` and the slot again in bootloader fastboot before flashing. [Install and rollback for HyperOS 4](../releases/dew-bakasu-hyperos4-20261221/README.md)

| `PROFILE` | Firmware used for validation | Kernel release | BakaSU and SUSFS |
| --- | --- | --- | --- |
| `hyperos4` | `OS4.0.8.0.XBNMIXM` Global | `6.6.118-android15-8-gc4127a25dcf3-ab15863337-4k` | v1.0.0 (35341) and v2.4.0 |
| `hyperos3` (default) | `OS3.0.301.0.WBNEUXM` EEA vendor with ProjectInfinity-X Android 16 | `6.6.118-android15-8-ge56cf6b09cca-ab15511674-4k` | v4.2.0-rc3 and v2.3.0 |

The HyperOS 4 kernel also booted Infinity-X GSI build `1797585685` on Android 17 with the same vendor firmware, after formatting `/data`. Device testing covered slot A.

## Set up the host

Use a Linux x86-64 host, a case-sensitive filesystem, internet access, and enough free space for an AOSP kernel checkout and Bazel outputs. Install `git`, Python 3, Google's `repo` launcher, `tar`, `zip`, `unzip`, GNU coreutils, and `strings` from binutils. On Debian or Ubuntu, an example starting point is `sudo apt install git python3 tar zip unzip coreutils binutils`. Check `repo --version` before starting. The AOSP manifest provides Kleaf, the compiler, and the build tools. [Google's Repo installation guide](https://source.android.com/docs/setup/download)

```sh
git clone https://github.com/0xra0/Dew_Kernel.git
cd Dew_Kernel
PROFILE=hyperos4 ./build.sh all
```

`hyperos4` uses `.build/dew-6.6.118-hyperos4/workspace` and `.build/dew-6.6.118-hyperos4/output`. `hyperos3` keeps the existing `.build/dew-6.6.118` layout. To build on another drive, set both paths for each invocation:

```sh
PROFILE=hyperos4 WORKSPACE=/path/to/dew-os4/workspace \
  OUTPUT=/path/to/dew-os4/output JOBS=4 ./build.sh all
```

`JOBS` sets the Repo sync parallelism. `REPO_BIN` can point to the Repo launcher when it is outside `PATH`. Give each profile its own workspace so the pinned source trees and build outputs match.

## Build in stages

```sh
export PROFILE=hyperos4
./build.sh prepare
./build.sh build
./build.sh package
```

1. `prepare` initializes the AOSP workspace, checks out the pinned kernel, BakaSU, and AnyKernel3 revisions, and applies the recorded source changes. The HyperOS 4 AOSP manifest comes from the published release tag and pins the toolchain and build dependencies as well as `kernel/common`. The HyperOS 3 build preserves its original manifest branch and pins `kernel/common` separately. [HyperOS 4 manifest](../releases/dew-bakasu-hyperos4-20261221/aosp-manifest.xml)
2. `build` prepares the workspace and runs Kleaf `//common:kernel_aarch64_dist` with the profile's config fragment. The build log is in `$OUTPUT/build.log`. The kernel image is `$WORKSPACE/bazel-bin/common/kernel_aarch64/Image`. [Config inputs](../configs/README.md)
3. `package` copies the pinned AnyKernel3 template and the selected installer into a fresh staging directory. It checks the kernel release string, tests the ZIP, and prints its SHA-256. The HyperOS 4 result is `BakaSU-dew-GKI6.6.118-HyperOS4-SUSFS2.4.0-AnyKernel3-local.zip`. [Installer selection](../packaging/README.md)

To package a previously built image, prepare the selected workspace first, then run `PROFILE=hyperos4 KERNEL_IMAGE=/path/to/Image ./build.sh package`. The package check can detect a mismatched release string. It cannot establish vendor ABI compatibility. Keep a known-working `boot` image for your active slot and test a local build on the device before distributing it.

## Manager APK

The HyperOS 4 kernel recognizes the publisher-signed BakaSU v1.0.0 mobile manager. The tested arm64 APK is build `35341`. The in-app offer for `35348` was a manager beta, independent of the installed kernel. [BakaSU stable release](https://github.com/Baka-SU/BakaSU/releases/tag/v1.0.0) · [Beta workflow run](https://github.com/Baka-SU/BakaSU/actions/runs/50606809995)

For local manager development, check out BakaSU `v1.0.0`, install the SDK, NDK, and JVM versions declared by that checkout, then run from its `manager/` directory:

```sh
./gradlew :mobile:assembleRelease
```

The mobile APK is written under `mobile/build/outputs/apk/release/`. Upstream's full release workflow also packages its native `ksud` artifacts. A build without signing settings falls back to the debug certificate. That APK has a different certificate from the trusted publisher APK, which is why a local build can install yet fail to show working root. Use Android SDK `apksigner verify --print-certs` to check an APK before testing it. [Upstream manager build workflow](https://github.com/Baka-SU/BakaSU/blob/v1.0.0/.github/workflows/build-manager.yml)

## Recovery companion

The kernel builder produces the AnyKernel3 ZIP. Use the corrected `vendor_boot` from the HyperOS 4 release when you need OrangeFox on `OS4.0.8.0.XBNMIXM`. Its build record identifies the exact stock platform ramdisk, DTB and command line, and the original r2 recovery fragment. For full OrangeFox source builds and their prerequisites, use the companion repository. [HyperOS 4 recovery repack](../releases/dew-bakasu-hyperos4-20261221/README.md#source-and-recovery-build-record) · [Dew_Recovery build notes](https://github.com/0xra0/Dew_Recovery/blob/main/BUILD-NOTES.md)

## Build the optional Wi-Fi module

The Wi-Fi ZIP is a separate BakaSU package for the HyperOS 4 kernel. Repackage it with `rfkill.ko` from the same Kleaf build as the `Image` you will run, since a fresh build can generate a different module-signing key. [Wi-Fi module source and build steps](WIFI.md#build-the-wi-fi-zip)
