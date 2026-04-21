#!/system/bin/sh

DISABLED_LIST="/data/adb/modules/debloater/disabled.list"

[ -f "$DISABLED_LIST" ] || exit 0

while IFS= read -r path || [ -n "$path" ]; do
    [ -z "$path" ] && continue
    [ -d "$path" ] || continue
    
    # 如果已挂载则先卸载
    if mountpoint -q "$path" 2>/dev/null; then
        umount "$path" 2>/dev/null || true
    fi
    
    # 挂载空 tmpfs 覆盖
    mount -t tmpfs tmpfs "$path" 2>/dev/null || true
done < "$DISABLED_LIST"

exit 0
