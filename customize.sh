##########################################################################################
#
# MMT Extended Config Script - Ultimate Deep Cleaner
#
##########################################################################################

##########################################################################################
# Config Flags
##########################################################################################

# Minimum Android version (API 26 = Android 8.0). Cleaner uses /proc/pressure,
# ZRAM compact and drop_caches which need a reasonably modern kernel.
MINAPI=26
#MAXAPI=35
#DYNLIB=true
#PARTOVER=true
#PARTITIONS=""

##########################################################################################
# Replace list
##########################################################################################

# This module does not replace any system files - it only runs cleaner.sh
# on demand (Action button / WebUI) or at boot if BOOT_CLEAN=1.
REPLACE_EXAMPLE="
/system/app/Youtube
/system/priv-app/SystemUI
/system/priv-app/Settings
/system/framework
"

REPLACE="
"

##########################################################################################
# Permissions
##########################################################################################

set_permissions() {
  # Scripts must be executable (MMT defaults everything to 0644)
  set_perm $MODPATH/action.sh 0 0 0755
  set_perm $MODPATH/cleaner.sh 0 0 0755
  set_perm $MODPATH/service.sh 0 0 0755
  set_perm $MODPATH/config.sh 0 0 0644
  set_perm_recursive $MODPATH/webroot 0 0 0755 0644
}

##########################################################################################
# MMT Extended Logic - Don't modify anything after this
##########################################################################################

SKIPUNZIP=1
unzip -qjo "$ZIPFILE" 'common/functions.sh' -d $TMPDIR >&2
. $TMPDIR/functions.sh
