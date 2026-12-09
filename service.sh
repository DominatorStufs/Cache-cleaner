#!/system/bin/sh
# Optional boot auto-clean. Does nothing unless BOOT_CLEAN=1 in config.sh.
MODDIR=${0%/*}
[ -f "$MODDIR/cleaner.sh" ] || MODDIR=/data/adb/modules/ultimate-deep-cleaner
[ -f "$MODDIR/config.sh" ] && . "$MODDIR/config.sh"
[ "$BOOT_CLEAN" = "1" ] || exit 0
_i=0
while [ "$(getprop sys.boot_completed)" != "1" ]; do
  sleep 2
  _i=$((_i + 1))
  [ "$_i" -gt 60 ] && break
done
sleep 15
sh "$MODDIR/cleaner.sh" --quiet > /data/local/tmp/ultimate_cleaner_boot.log 2>&1
exit 0
