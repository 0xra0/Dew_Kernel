# Wi-Fi fix for dew on HyperOS 4.0.8.0

This add-on targets the published Dew_Kernel BakaSU v1.0.0 build with kernel release `6.6.118-android15-8-gc4127a25dcf3-ab15863337-4k` on `OS4.0.8.0.XBNMIXM`. The affected setup used Infinity-X GSI build `1797585685` on Android 17, slot A. [Kernel release and downloads](https://github.com/0xra0/Dew_Kernel/releases/tag/v6.6.118-hyperos4-20261221)

## What failed

```text
rfkill: exports protected symbol rfkill_alloc
wlan_drv_gen4m_6768: Unknown symbol cfg80211_scan_done (err -2)
```

The stock `system_dlkm` contains `rfkill.ko` signed by the stock kernel build. The custom kernel trusts its own module-signing certificate. It rejects the stock `rfkill` when it tries to export a protected GKI symbol. `cfg80211` depends on `rfkill`, and MediaTek’s `wlan_drv_gen4m_6768` depends on `cfg80211`. Android could never start its Wi-Fi interface. Settings reported input-dispatch timeouts while the Wi-Fi service was stalled.

Loading the signed replacement after Android had started made the modules appear in `/proc/modules`, but the MediaTek Wi-Fi startup still failed with a missing WLAN probe callback. Loading the signed `rfkill` and stock `cfg80211` in BakaSU’s `post-fs-data` stage let the vendor WLAN startup register its callback and initialize Wi-Fi. The driver and firmware could then scan and associate normally.

The installed `system_dlkm` is verified against Xiaomi’s signed AVB metadata. The BakaSU module loads the kernel-signed `rfkill.ko` from its module directory and the existing `cfg80211.ko` from `vendor_dlkm`. The normal kernel loader enforces module signatures and the phone continues to use its verified partitions. [Boot script](../packaging/dew-signed-wifi/post-fs-data.sh)

After installing the release ZIP and rebooting on the tested setup, ADB confirmed `sys.boot_completed=1`, all three modules loaded, Wi-Fi reconnected and obtained an IP address, and `ro.boot.veritymode` reported `enforcing`.

## Install and verify

1. Download `Dew-signed-WiFi-OS4.0.8.0-v1.0.0.zip` and `WIFI_SHA256SUMS`. Run `sha256sum -c WIFI_SHA256SUMS` in the download directory. [Release assets](https://github.com/0xra0/Dew_Kernel/releases/tag/v6.6.118-hyperos4-20261221)
2. Open **Modules** in BakaSU Manager, install the Wi-Fi ZIP from storage, and reboot Android.
3. Connect to Wi-Fi and check the phone has an IP address. If you are diagnosing over ADB, these commands report boot completion, verity, loaded modules, and Wi-Fi status:

   ```sh
   adb shell 'getprop sys.boot_completed; getprop ro.boot.veritymode'
   adb shell 'grep -E "^(rfkill|cfg80211|wlan_drv_gen4m_6768) " /proc/modules'
   adb logcat -d -s DewSignedWifi:I
   adb shell cmd wifi status
   ```

To roll back, disable or remove **Dew signed Wi-Fi dependencies** in BakaSU Manager and reboot. Android uses the normal stock module loading path again.

## Build the Wi-Fi ZIP

Use `rfkill.ko` from the same Kleaf build as the kernel `Image`. A matching release string alone cannot identify the signing key. Building the module with one key and running the kernel from another build recreates the failure. The released ZIP was built with the `rfkill.ko` from the published kernel’s signing key. [Kernel build guide](BUILD.md)

From the repository root, set `kernel_out` to the built Kleaf output and copy the signed module into the installer template:

```sh
kernel_out=/path/to/workspace/bazel-bin/common/kernel_aarch64
stage=$(mktemp -d)
cp packaging/dew-signed-wifi/{module.prop,post-fs-data.sh,skip_mount} "$stage/"
cp "$kernel_out/rfkill.ko" "$stage/"
modinfo -F sig_key "$stage/rfkill.ko"
openssl x509 -inform DER -in "$kernel_out/signing_key.x509" -noout -serial
output="$PWD/Dew-signed-WiFi-OS4.0.8.0-v1.0.0-local.zip"
(cd "$stage" && zip "$output" module.prop post-fs-data.sh rfkill.ko skip_mount)
unzip -tq "$output"
```

The module key ID and certificate serial should agree after removing the colons. Keep the module signing private key in the build environment. The ZIP contains the signed module and startup script.
