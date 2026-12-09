#!/system/bin/sh
# Ultimate Deep Cleaner V13 (Improved) - MMT-Extended Magisk/KernelSU module
# Runs on demand via Action button / WebUI, or at boot if BOOT_CLEAN=1.
# NOTE: MMT-Extended strips comment lines from *.sh on install - harmless here.
# All invocations use `sh cleaner.sh`, so the shebang is not required at runtime.

PATH=/system/bin:/system/xbin:$PATH

MODDIR=${0%/*}
[ -f "$MODDIR/cleaner.sh" ] || MODDIR=/data/adb/modules/ultimate-deep-cleaner
CONFIG="$MODDIR/config.sh"
LOG=/data/local/tmp/ultimate_cleaner.log
STATUS=/data/local/tmp/ultimate_cleaner.status

# Defaults (overridden by config.sh if present)
CLEAN_APP_CACHE=1
CLEAN_EXTERNAL_CACHE=1
CLEAN_CODE_CACHE=1
CLEAN_TMP=1
CLEAN_CRASH=1
CLEAN_TERMUX=1
CLEAN_THUMBNAILS=0
KILL_ALL=1
DROP_CACHES=1
COMPACT_MEMORY=1
ZRAM_COMPACT=1
PM_TRIM=0
BOOT_CLEAN=0

[ -f "$CONFIG" ] && . "$CONFIG"

if [ "$(id -u)" != "0" ]; then
  echo "ERROR: root required (id -u != 0). Run via Magisk/KernelSU Action button or WebUI."
  exit 1
fi

LOCK=/data/local/tmp/ultimate_cleaner.lock
if [ -d "$LOCK" ]; then
  echo "Cleaner already running (lock exists: $LOCK). Aborting."
  exit 1
fi
mkdir "$LOCK" 2>/dev/null || { echo "Cannot create lock $LOCK"; exit 1; }
trap 'rmdir "$LOCK" 2>/dev/null' EXIT
trap 'exit 1' INT TERM HUP

: > "$LOG" 2>/dev/null || LOG=/dev/null

log() {
  echo "$*"
  echo "$*" >> "$LOG" 2>/dev/null
}

TOTAL_FILES=0

clean_dir() {
  _dir="$1"
  [ -n "$_dir" ] || return 0
  [ "$_dir" = "/" ] && return 0
  [ -d "$_dir" ] || return 0
  [ -L "$_dir" ] && return 0
  _n=$(find "$_dir" -xdev -mindepth 1 -type f 2>/dev/null | wc -l)
  _n=$(echo $_n)
  find "$_dir" -xdev -mindepth 1 -type f -delete 2>/dev/null
  find "$_dir" -xdev -depth -mindepth 1 -type d -empty -delete 2>/dev/null
  TOTAL_FILES=$((TOTAL_FILES + _n))
  log "[CLEAN] $_dir ($_n files)"
}

free_kb() {
  df -k /data 2>/dev/null | awk 'NR==2 {print $4}'
}

mem_report() {
  if command -v free >/dev/null 2>&1; then
    free -m 2>/dev/null
  else
    grep -E "^(MemTotal|MemFree|MemAvailable|Cached|SwapTotal|SwapFree):" /proc/meminfo 2>/dev/null
  fi
}

kernel_write() {
  [ -w "$1" ] || return 1
  echo "$2" > "$1" 2>/dev/null
}

log "========================================"
log "  ULTIMATE DEEP CLEANER V13 (Improved)"
log "  $(date '+%Y-%m-%d %H:%M:%S')"
log "========================================"

log "[1/15] Storage & Memory (before)"
BEFORE=$(free_kb)
df -h /data 2>/dev/null | while read _l; do log "  $_l"; done
mem_report | while read _l; do log "  $_l"; done

if [ "$PM_TRIM" = "1" ]; then
  log "[2/15] pm trim-caches (light trim: max 100M per app)"
  if pm trim-caches 100M 2>/dev/null; then
    log "  [OK] pm trim-caches done"
  else
    log "  [SKIP] pm trim-caches failed"
  fi
else
  log "[2/15] pm trim-caches SKIPPED (disabled in config)"
fi

if [ "$CLEAN_APP_CACHE" = "1" ]; then
  log "[3/15] Internal app cache (/data/user, /data/user_de)"
  for _base in /data/user /data/user_de; do
    [ -d "$_base" ] || continue
    for _app in "$_base"/*/*; do
      [ -d "$_app" ] || continue
      [ -L "$_app" ] && continue
      clean_dir "$_app/cache"
    done
  done
else
  log "[3/15] Internal app cache SKIPPED (disabled in config)"
fi

if [ "$CLEAN_EXTERNAL_CACHE" = "1" ]; then
  log "[4/15] External app cache (/sdcard/Android/data)"
  for _app in /data/media/*/Android/data/*; do
    [ -d "$_app" ] || continue
    [ -L "$_app" ] && continue
    clean_dir "$_app/cache"
  done
else
  log "[4/15] External app cache SKIPPED (disabled in config)"
fi

if [ "$CLEAN_CODE_CACHE" = "1" ]; then
  log "[5/15] App code cache (DEX/ART)"
  for _base in /data/user /data/user_de; do
    [ -d "$_base" ] || continue
    for _app in "$_base"/*/*; do
      [ -d "$_app" ] || continue
      [ -L "$_app" ] && continue
      clean_dir "$_app/code_cache"
    done
  done
else
  log "[5/15] App code cache SKIPPED (disabled in config)"
fi

if [ "$CLEAN_TMP" = "1" ]; then
  log "[6/15] Old temp junk (/data/local/tmp, +7 days)"
  [ -d /data/local/tmp ] && find /data/local/tmp -xdev -type f -mtime +7 \( -name "*.tmp" -o -name "*.temp" \) -delete 2>/dev/null
  log "  done"
else
  log "[6/15] Old temp junk SKIPPED (disabled in config)"
fi

if [ "$CLEAN_CRASH" = "1" ]; then
  log "[7/15] Old crash reports (+7 days)"
  for _dir in /data/anr /data/tombstones /data/system/dropbox; do
    [ -d "$_dir" ] || continue
    [ -L "$_dir" ] && continue
    find "$_dir" -xdev -type f -mtime +7 -delete 2>/dev/null
    log "  $_dir done"
  done
else
  log "[7/15] Old crash reports SKIPPED (disabled in config)"
fi

if [ "$CLEAN_TERMUX" = "1" ]; then
  log "[8/15] Termux package cache (*.deb)"
  for _dir in /data/user/*/com.termux/files/usr/var/cache/apt/archives; do
    [ -d "$_dir" ] || continue
    find "$_dir" -maxdepth 1 -type f -name "*.deb" -delete 2>/dev/null
    log "  $_dir done"
  done
else
  log "[8/15] Termux package cache SKIPPED (disabled in config)"
fi

if [ "$CLEAN_THUMBNAILS" = "1" ]; then
  log "[9/15] Gallery thumbnails (will regenerate - gallery slow on first open)"
  for _dir in /data/media/*/DCIM/.thumbnails /data/media/*/Pictures/.thumbnails; do
    clean_dir "$_dir"
  done
else
  log "[9/15] Gallery thumbnails SKIPPED (disabled in config)"
fi

if [ "$KILL_ALL" = "1" ]; then
  log "[10/15] Killing background processes (am kill-all) - apps will restart"
  if am kill-all 2>/dev/null; then
    log "  kill-all sent"
  else
    log "  [SKIP] kill-all failed"
  fi
else
  log "[10/15] Kill background processes SKIPPED (disabled in config)"
fi

log "[11/15] Filesystem sync"
sync 2>/dev/null

if [ "$DROP_CACHES" = "1" ]; then
  log "[12/15] Kernel page cache drop (drop_caches=3)"
  if kernel_write /proc/sys/vm/drop_caches 3; then
    log "  [OK] drop_caches"
  else
    log "  [SKIP] drop_caches not writable"
  fi
else
  log "[12/15] Kernel page cache drop SKIPPED (disabled in config)"
fi

if [ "$COMPACT_MEMORY" = "1" ]; then
  log "[13/15] Physical memory compaction (compact_memory=1)"
  if kernel_write /proc/sys/vm/compact_memory 1; then
    log "  [OK] compact_memory"
  else
    log "  [SKIP] compact_memory not supported on this kernel"
  fi
else
  log "[13/15] Memory compaction SKIPPED (disabled in config)"
fi

if [ "$ZRAM_COMPACT" = "1" ]; then
  log "[14/15] ZRAM compaction"
  for _dev in /sys/block/zram*; do
    [ -d "$_dev" ] || continue
    if kernel_write "$_dev/compact" 1; then
      log "  [OK] $_dev/compact"
    else
      log "  [SKIP] $_dev/compact not writable"
    fi
  done
else
  log "[14/15] ZRAM compaction SKIPPED (disabled in config)"
fi

log "[15/15] Final report"
AFTER=$(free_kb)
log "===== STORAGE ====="
df -h /data 2>/dev/null | while read _l; do log "  $_l"; done
if [ -n "$BEFORE" ] && [ -n "$AFTER" ]; then
  log "Net storage change: $(((AFTER - BEFORE) / 1024)) MB (positive = freed)"
fi
log "Files deleted (counted): $TOTAL_FILES"
log "===== RAM ====="
mem_report | while read _l; do log "  $_l"; done
grep -E "^(MemTotal|MemFree|MemAvailable|Cached|SwapTotal|SwapFree):" /proc/meminfo 2>/dev/null | while read _l; do log "  $_l"; done
log "===== ZRAM ====="
cat /proc/swaps 2>/dev/null | while read _l; do log "  $_l"; done
for _dev in /sys/block/zram*; do
  [ -r "$_dev/mm_stat" ] || continue
  cat "$_dev/mm_stat" 2>/dev/null | while read _l; do log "  $_l"; done
done
log "===== SYSTEM PRESSURE ====="
for _type in cpu memory io; do
  log "[$_type]"
  cat "/proc/pressure/$_type" 2>/dev/null | while read _l; do log "  $_l"; done
done

{
  echo "time=$(date '+%Y-%m-%d %H:%M:%S')"
  echo "before_kb=$BEFORE"
  echo "after_kb=$AFTER"
  echo "files=$TOTAL_FILES"
} > "$STATUS" 2>/dev/null

log "========================================"
log "       DEEP CLEANING COMPLETED"
log "========================================"
exit 0
