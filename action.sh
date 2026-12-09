#!/system/bin/sh
# Magisk / KernelSU Action button.
# The cleaner prints its own progress bar and summary.
MODDIR=${0%/*}
[ -f "$MODDIR/cleaner.sh" ] || MODDIR=/data/adb/modules/ultimate-deep-cleaner
exec sh "$MODDIR/cleaner.sh"
