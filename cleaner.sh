#!/system/bin/sh
# Ultimate Deep Cleaner V13 - MMT-Extended Magisk/KernelSU module
# Usage: sh cleaner.sh [--full | --quiet]
#   (default)  progress bar + summary   <- Action button
#   --full     everything on screen     <- debugging
#   --quiet    summary only             <- WebUI / boot
# MMT-Extended strips "#" comment lines on install - every script is run
# through `sh`, so the shebang is not needed at runtime.

PATH=/system/bin:/system/xbin:$PATH

MODDIR=${0%/*}
[ -f "$MODDIR/cleaner.sh" ] || MODDIR=/data/adb/modules/ultimate-deep-cleaner
CONFIG="$MODDIR/config.sh"

TMPDIR_BASE=/data/local/tmp
LOG="$TMPDIR_BASE/ultimate_cleaner.log"
STATUS="$TMPDIR_BASE/ultimate_cleaner.status"
PROGRESS="$TMPDIR_BASE/ultimate_cleaner.progress"
LOCK="$TMPDIR_BASE/ultimate_cleaner.lock"

MODE=pretty
FORCE=0
for _arg in "$@"; do
  case "$_arg" in
    --full|-v|full)   MODE=full ;;
    --quiet|-q|quiet) MODE=quiet ;;
    --force|-f|force) FORCE=1 ;;
  esac
done

# Defaults - config.sh overrides these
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

# ---------------------------------------------------------------- header ---
[ "$MODE" = "quiet" ] || {
  echo ""
  echo "  Ultimate Deep Cleaner"
  echo "  --------------------------------"
  echo ""
}

if [ "$(id -u)" != "0" ]; then
  echo "  Root nahi mila. Ise Magisk/KernelSU manager ke Action button"
  echo "  ya WebUI se chalao."
  echo ""
  exit 1
fi

# ------------------------------------------------------------------ lock ---
# A previous run can be killed by the manager when you close the Action
# screen. Its EXIT trap never runs, so the lock folder stays behind.
# Never trust the folder alone - check whether the owning pid is alive.
case "$LOCK" in
  /data/local/tmp/ultimate_cleaner.lock) ;;
  *) echo "  Aborting: unexpected lock path '$LOCK'"; exit 1 ;;
esac

RUNNING_PID=""
STALE_CLEARED=0

if [ "$FORCE" = "1" ]; then
  rm -rf "$LOCK" 2>/dev/null
fi

take_lock() {
  mkdir "$LOCK" 2>/dev/null || return 1
  echo $$ > "$LOCK/pid" 2>/dev/null
  return 0
}

if ! take_lock; then
  _pid=$(cat "$LOCK/pid" 2>/dev/null)
  if [ -z "$_pid" ]; then
    # lock from an older version (no pid file) - one second of grace
    sleep 1
    _pid=$(cat "$LOCK/pid" 2>/dev/null)
  fi
  if [ -n "$_pid" ] && kill -0 "$_pid" 2>/dev/null; then
    RUNNING_PID=$_pid
  fi
  if [ -n "$RUNNING_PID" ]; then
    echo "  Cleaner abhi chal raha hai (pid $RUNNING_PID)."
    echo "  Rukna ho to: kill $RUNNING_PID"
    echo "  Ya: sh cleaner.sh --force"
    echo ""
    exit 1
  fi
  rm -rf "$LOCK" 2>/dev/null
  if ! take_lock; then
    echo "  Lock nahi hata paya: $LOCK"
    echo "  Manually: rm -rf $LOCK"
    echo ""
    exit 1
  fi
  STALE_CLEARED=1
fi

trap 'rm -rf "$LOCK" 2>/dev/null; rm -f "$PROGRESS" 2>/dev/null' EXIT
trap 'exit 1' INT TERM HUP
trap '' PIPE

if [ "$STALE_CLEARED" = "1" ] && [ "$MODE" != "quiet" ]; then
  echo "  Pichla run adhoora chala tha - purana lock hata diya."
  echo ""
fi

START_TS=$(date +%s 2>/dev/null)
TOTAL_FILES=0
DIRS_HIT=0
TOTAL_STEPS=12
STEP=0

# ---------------------------------------------------------------- output ---
# log    -> always to file, to screen in pretty/full
# vlog   -> always to file, to screen only in --full
# bar    -> screen only in pretty/full
log() {
  printf '%s\n' "$*" >> "$LOG" 2>/dev/null
  [ "$MODE" = "quiet" ] || printf '%s\n' "$*" 2>/dev/null
}

# detail lines go to the file only; --full dumps them at the end
vlog() {
  printf '%s\n' "$*" >> "$LOG" 2>/dev/null
}

# file only - keeps the Action screen clean
flog() {
  printf '%s\n' "$*" >> "$LOG" 2>/dev/null
}

bar() {
  STEP=$((STEP + 1))
  _pct=$((STEP * 100 / TOTAL_STEPS))
  _fill=$((_pct * 20 / 100))
  _empty=$((20 - _fill))
  _b=""
  _i=0
  while [ $_i -lt $_fill ]; do _b="${_b}="; _i=$((_i + 1)); done
  _i=0
  while [ $_i -lt $_empty ]; do _b="${_b}-"; _i=$((_i + 1)); done
  printf '%s\n' "$_pct" > "$PROGRESS" 2>/dev/null
  [ "$MODE" = "quiet" ] && return 0
  printf '  [%s] %3s%%  %s\n' "$_b" "$_pct" "$1" 2>/dev/null
}

# ---------------------------------------------------------------- helpers ---
clean_dir() {
  _dir="$1"
  [ -n "$_dir" ] || return 0
  case "$_dir" in
    /|*/..|*/../*|*/.|*/.cache/..) return 0 ;;
  esac
  [ -d "$_dir" ] || return 0
  [ -L "$_dir" ] && return 0
  _n=$(find "$_dir" -xdev -mindepth 1 -type f -print -delete 2>/dev/null | wc -l)
  _n=$(echo $_n)
  [ "$_n" -gt 0 ] || return 0
  find "$_dir" -xdev -depth -mindepth 1 -type d -empty -delete 2>/dev/null
  TOTAL_FILES=$((TOTAL_FILES + _n))
  DIRS_HIT=$((DIRS_HIT + 1))
  vlog "    $_dir  ($_n)"
}

free_kb() {
  df -k /data 2>/dev/null | awk 'NR==2 {print $4}'
}

kernel_write() {
  [ -w "$1" ] || return 1
  echo "$2" > "$1" 2>/dev/null
}

human_kb() {
  _kb=$1
  if [ "$_kb" -ge 1048576 ]; then
    echo "$((_kb / 1048576)).$(((_kb % 1048576) * 10 / 1048576)) GB"
  elif [ "$_kb" -ge 1024 ]; then
    echo "$((_kb / 1024)) MB"
  else
    echo "$_kb KB"
  fi
}

# ------------------------------------------------------------------ start ---
flog "$(date '+%Y-%m-%d %H:%M:%S')  start  pid $$"
BEFORE=$(free_kb)

# 1 - scan
bar "Scanning"
[ -n "$BEFORE" ] && vlog "  before: $BEFORE KB free on /data"

# 2 - pm trim
if [ "$PM_TRIM" = "1" ]; then
  pm trim-caches 100M >/dev/null 2>&1 && vlog "  pm trim-caches: ok" || vlog "  pm trim-caches: failed"
  bar "App caches trimmed"
else
  bar "App caches (trim off)"
fi

# 3 - internal cache
if [ "$CLEAN_APP_CACHE" = "1" ]; then
  for _base in /data/user /data/user_de; do
    [ -d "$_base" ] || continue
    for _app in "$_base"/*/*; do
      [ -d "$_app" ] || continue
      [ -L "$_app" ] && continue
      clean_dir "$_app/cache"
    done
  done
  bar "App cache"
else
  bar "App cache (off)"
fi

# 4 - external cache
if [ "$CLEAN_EXTERNAL_CACHE" = "1" ]; then
  for _app in /data/media/*/Android/data/*; do
    [ -d "$_app" ] || continue
    [ -L "$_app" ] && continue
    clean_dir "$_app/cache"
  done
  bar "External cache"
else
  bar "External cache (off)"
fi

# 5 - code cache
if [ "$CLEAN_CODE_CACHE" = "1" ]; then
  for _base in /data/user /data/user_de; do
    [ -d "$_base" ] || continue
    for _app in "$_base"/*/*; do
      [ -d "$_app" ] || continue
      [ -L "$_app" ] && continue
      clean_dir "$_app/code_cache"
    done
  done
  bar "Code cache"
else
  bar "Code cache (off)"
fi

# 6 - temp files
if [ "$CLEAN_TMP" = "1" ]; then
  if [ -d /data/local/tmp ]; then
    _n=$(find /data/local/tmp -xdev -type f -mtime +7 \( -name "*.tmp" -o -name "*.temp" \) -print -delete 2>/dev/null | wc -l)
    _n=$(echo $_n)
    TOTAL_FILES=$((TOTAL_FILES + _n))
    [ "$_n" -gt 0 ] && vlog "    /data/local/tmp  ($_n old temp)"
  fi
  bar "Temp files"
else
  bar "Temp files (off)"
fi

# 7 - crash reports
if [ "$CLEAN_CRASH" = "1" ]; then
  for _dir in /data/anr /data/tombstones /data/system/dropbox; do
    [ -d "$_dir" ] || continue
    [ -L "$_dir" ] && continue
    _n=$(find "$_dir" -xdev -type f -mtime +7 -print -delete 2>/dev/null | wc -l)
    _n=$(echo $_n)
    TOTAL_FILES=$((TOTAL_FILES + _n))
    [ "$_n" -gt 0 ] && vlog "    $_dir  ($_n old)"
  done
  bar "Crash reports"
else
  bar "Crash reports (off)"
fi

# 8 - termux
if [ "$CLEAN_TERMUX" = "1" ]; then
  for _dir in /data/user/*/com.termux/files/usr/var/cache/apt/archives; do
    [ -d "$_dir" ] || continue
    _n=$(find "$_dir" -maxdepth 1 -type f -name "*.deb" -print -delete 2>/dev/null | wc -l)
    _n=$(echo $_n)
    TOTAL_FILES=$((TOTAL_FILES + _n))
    [ "$_n" -gt 0 ] && vlog "    termux  ($_n .deb)"
  done
  bar "Termux cache"
else
  bar "Termux cache (off)"
fi

# 9 - thumbnails
if [ "$CLEAN_THUMBNAILS" = "1" ]; then
  for _dir in /data/media/*/DCIM/.thumbnails /data/media/*/Pictures/.thumbnails; do
    clean_dir "$_dir"
  done
  bar "Thumbnails"
else
  bar "Thumbnails (off)"
fi

# 10 - kill background
if [ "$KILL_ALL" = "1" ]; then
  am kill-all >/dev/null 2>&1 && vlog "  am kill-all: ok" || vlog "  am kill-all: failed"
  bar "Apps closed"
else
  bar "Apps closed (off)"
fi

# 11 - sync
sync 2>/dev/null
bar "Syncing"

# 12 - kernel + memory
if [ "$DROP_CACHES" = "1" ]; then
  kernel_write /proc/sys/vm/drop_caches 3 && vlog "  drop_caches: ok" || vlog "  drop_caches: skipped"
fi
if [ "$COMPACT_MEMORY" = "1" ]; then
  kernel_write /proc/sys/vm/compact_memory 1 && vlog "  compact_memory: ok" || vlog "  compact_memory: skipped"
fi
if [ "$ZRAM_COMPACT" = "1" ]; then
  for _dev in /sys/block/zram*; do
    [ -d "$_dev" ] || continue
    kernel_write "$_dev/compact" 1 && vlog "  $_dev/compact: ok" || vlog "  $_dev/compact: skipped"
  done
fi
bar "Memory"

# ----------------------------------------------------------------- report ---
AFTER=$(free_kb)
END_TS=$(date +%s 2>/dev/null)
DUR=$((END_TS - START_TS))
[ "$DUR" -ge 0 ] || DUR=0

FREED=0
if [ -n "$BEFORE" ] && [ -n "$AFTER" ]; then
  FREED=$(((AFTER - BEFORE) / 1024))
  [ "$FREED" -ge 0 ] || FREED=0
fi

{
  echo "time=$(date '+%Y-%m-%d %H:%M:%S')"
  echo "before_kb=$BEFORE"
  echo "after_kb=$AFTER"
  echo "files=$TOTAL_FILES"
  echo "dirs=$DIRS_HIT"
  echo "seconds=$DUR"
} > "$STATUS" 2>/dev/null
printf '100\n' > "$PROGRESS" 2>/dev/null

log ""
log "  Done in ${DUR}s"
log ""
log "  Files cleaned     $TOTAL_FILES"
log "  Folders emptied   $DIRS_HIT"
if [ -n "$BEFORE" ] && [ -n "$AFTER" ]; then
  log "  Space freed       $(human_kb $((FREED * 1024)))"
fi
log ""

if [ "$MODE" = "full" ]; then
  printf '\n  ---- activity log ----\n'
  sed 's/^/  /' "$LOG" 2>/dev/null
  printf '\n'
fi

exit 0
