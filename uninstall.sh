# remove runtime files created by the cleaner
rm -f /data/local/tmp/ultimate_cleaner.log \
      /data/local/tmp/ultimate_cleaner.status \
      /data/local/tmp/ultimate_cleaner.progress \
      /data/local/tmp/ultimate_cleaner_boot.log 2>/dev/null
rm -rf /data/local/tmp/ultimate_cleaner.lock 2>/dev/null

# Don't modify anything after this
if [ -f $INFO ]; then
  while read LINE; do
    if [ "$(echo -n $LINE | tail -c 1)" == "~" ]; then
      continue
    elif [ -f "$LINE~" ]; then
      mv -f $LINE~ $LINE
    else
      rm -f $LINE
      while true; do
        LINE=$(dirname $LINE)
        [ "$(ls -A $LINE 2>/dev/null)" ] && break 1 || rm -rf $LINE
      done
    fi
  done < $INFO
  rm -f $INFO
fi