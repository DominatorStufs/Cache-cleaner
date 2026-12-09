#!/system/bin/sh
# Magisk/KernelSU Action button - runs the deep cleaner on demand.
# Output is shown in the manager. Full log: /data/local/tmp/ultimate_cleaner.log
MODDIR=${0%/*}
[ -f "$MODDIR/cleaner.sh" ] || MODDIR=/data/adb/modules/ultimate-deep-cleaner
echo "Ultimate Deep Cleaner - starting..."
sh "$MODDIR/cleaner.sh"
echo "Done. Log: /data/local/tmp/ultimate_cleaner.log"
exit 0
