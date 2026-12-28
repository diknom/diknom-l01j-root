#!/usr/bin/env bash
# Langkah 4: TWRP us996. Butuh: Android sudah boot dengan eng aboot & root sementara masih hidup.
# Pakai: ./scripts/04-twrp.sh [serial-adb]
set -euo pipefail
cd "$(dirname "$0")/.."
SERIAL="${1:-${SERIAL:-}}"
A=(adb); [ -n "$SERIAL" ] && A+=(-s "$SERIAL")
T=files/twrp-3.7.0_9-0-us996.img

echo "== 1) fastboot flash recovery =="
"${A[@]}" reboot bootloader
sleep 5
fastboot flash recovery "$T"
fastboot reboot
echo "menunggu Android boot..."
"${A[@]}" wait-for-device
while [ "$("${A[@]}" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" != 1 ]; do sleep 3; done

echo "== 2) tulis TWRP lewat dd + reboot recovery (LG mengabaikan fastboot reboot recovery) =="
"${A[@]}" push "$T" /data/local/tmp/twrp.img
"${A[@]}" shell 'cd /data/local/tmp && ./su -c "dd if=/data/local/tmp/twrp.img of=/dev/block/bootdevice/by-name/recovery bs=4096; sync; reboot recovery"'
sleep 20
"${A[@]}" devices
echo "Harus muncul: <serial>  recovery  -> TWRP aktif"
