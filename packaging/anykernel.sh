# AnyKernel3 Ramdisk Mod Script
# osm0sis @ xda-developers
#
# Device   : dew, HyperOS Global OS4.0.8.0.XBNMIXM
# Kernel   : BakaSU v1.0.0 GKI 6.6.118 + SUSFS v2.4.0
# Partition: /dev/block/by-name/boot  (GKI 2.0 — kernel-only boot image)
# SoC      : MediaTek MT6768

## AnyKernel setup
properties() { '
kernel.string=BakaSU GKI 6.6.118 for dew (HyperOS 4.0.8.0 Global)
do.devicecheck=1
do.modules=0
do.systemless=1
do.cleanup=1
do.cleanuponabort=0
device.name1=dew
device.name2=dew_global
device.name3=POCO_C85
device.name4=dew_in
device.name5=
supported.versions=14-17
supported.patchlevels=
'; }

# GKI 2.0 A/B device — boot partition, slot handled automatically
BLOCK=/dev/block/by-name/boot;
IS_SLOT_DEVICE=auto;
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;

## AnyKernel methods (DO NOT CHANGE)
. tools/ak3-core.sh;

## GKI: only replace the kernel Image, leave ramdisk untouched
split_boot;
flash_boot;
## end
