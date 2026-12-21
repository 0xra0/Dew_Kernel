# AnyKernel3 installers

`build.sh package` takes the pinned AnyKernel3 template and picks the installer for the selected firmware profile from [`packaging/`](../packaging/README.md). It checks the ARM64 `Image` release string and creates a recovery-flashable ZIP.

`anykernel3.sh` in this directory is the historical ReSukiSU 6.6.89 installer. Use the firmware-specific release for the current BakaSU GKI 6.6.118 packages. [Releases](https://github.com/0xra0/Dew_Kernel/releases)
