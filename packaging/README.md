# Packaging

| `PROFILE` | Installer | Tested firmware |
| --- | --- | --- |
| `hyperos4` | `anykernel.sh` | Global `OS4.0.8.0.XBNMIXM`, Android 17 |
| `hyperos3` | `anykernel-hyperos3.sh` | EEA vendor `OS3.0.301.0.WBNEUXM` with ProjectInfinity-X Android 16 |

Both installers update the active slot's `boot` image. Install them as ZIPs in recovery. The corrected HyperOS 4 OrangeFox image is a separate `vendor_boot` download. The Android version range inside an installer is a package check. Vendor compatibility depends on the matching firmware profile. [HyperOS 4 installation guide](../releases/dew-bakasu-hyperos4-20261221/README.md)
