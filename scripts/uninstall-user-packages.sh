#!/system/bin/sh
# 按包清单移除当前用户 0 的应用；不删除 /system 中的原始 APK。
# 用法：su -c 'sh /data/local/tmp/uninstall-user-packages.sh /data/local/tmp/packages.txt'
LIST=${1:-/data/local/tmp/packages.txt}
RESULT=${2:-/data/local/tmp/uninstall-result.txt}

if [ ! -f "$LIST" ]; then
  echo "Package list not found: $LIST"
  exit 1
fi

: > "$RESULT"
grep -v '^#' "$LIST" | while IFS= read -r p; do
  [ -z "$p" ] && continue
  if pm list packages --user 0 "$p" | grep -qx "package:$p"; then
    out=$(pm uninstall --user 0 "$p" 2>&1)
    echo "UNINSTALL $p :: $out" | tee -a "$RESULT"
  else
    echo "SKIP_ABSENT $p" | tee -a "$RESULT"
  fi
done
echo "UNINSTALL_BATCH_DONE" | tee -a "$RESULT"
