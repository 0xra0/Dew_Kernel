#!/system/bin/sh
set -e
module_dir=${0%/*}

[ "$(getprop ro.product.vendor.device)" = dew ] || exit 0
[ "$(getprop ro.vendor.build.version.incremental)" = OS4.0.8.0.XBNMIXM ] || exit 0
[ "$(uname -r)" = 6.6.118-android15-8-gc4127a25dcf3-ab15863337-4k ] || exit 0

if [ ! -d /sys/module/rfkill ]; then
    /system/bin/insmod "$module_dir/rfkill.ko"
fi
if [ ! -d /sys/module/cfg80211 ]; then
    /system/bin/insmod /vendor/lib/modules/cfg80211.ko
fi
/system/bin/log -t DewSignedWifi 'Signed Wi-Fi dependencies loaded'
