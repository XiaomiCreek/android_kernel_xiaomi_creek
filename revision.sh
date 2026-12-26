#!/bin/bash
# revision.sh OBJ: write the checked-out commits of the kernel and Wi-Fi source to OBJ/revision, only if they changed.
mkdir -p "$1"
for g in device/xiaomi/creek-kernel/.git device/xiaomi/creek-kernel/src/wlan-src/.git; do
    h=$(cat "$g/HEAD" 2>/dev/null)
    case "$h" in
        "ref: "*) cat "$g/${h#ref: }" "$g/packed-refs" 2>/dev/null ;;
        *) echo "$h" ;;
    esac
done > "$1/revision.new"
cmp -s "$1/revision.new" "$1/revision" || cp "$1/revision.new" "$1/revision"
