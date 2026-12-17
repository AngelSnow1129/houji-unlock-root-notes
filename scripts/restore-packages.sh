#!/system/bin/sh
# 在手机上以 root 运行；参数为已推送到手机的包清单。
# 用法：su -c 'sh /data/local/tmp/restore-packages.sh /data/local/tmp/packages.txt'
LIST=${1:-/data/local/tmp/houji-deep-debloat-packages.txt}

if [ ! -f "$LIST" ]; then
  echo "Package list not found: $LIST"
  exit 1
fi

grep -v '^#' "$LIST" | while IFS= read -r p; do
  [ -z "$p" ] && continue
  echo "RESTORE $p"
  cmd package install-existing --user 0 "$p" 2>&1
done

settings delete global ota_disable_automatic_update
settings delete secure miui_updates_auto_download
settings delete global miui_updates_auto_download
settings delete system update_auto_download

echo "RESTORE_DONE"
