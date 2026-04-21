#!/system/bin/sh

set -e

DISABLED_LIST="/data/adb/debloater/disabled.list"

[ -f "$DISABLED_LIST" ] || exit 0

while IFS= read -r path; do
    [ -z "$path" ] && continue
    [ -d "$path" ] || continue
    
    mountpoint -q "$path" 2>/dev/null && umount "$path" 2>/dev/null || true
    
    rm -rf "$path"/* 2>/dev/null || true
    mount -t tmpfs tmpfs "$path" 2>/dev/null || true
done < "$DISABLED_LIST"

exit 0
