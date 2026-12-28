#!/usr/bin/env bash
# Langkah 3: flash DirtySanta eng bootloader (aboot + abootbak) lewat root sementara.
# Pakai: ./scripts/03-flash-aboot.sh [serial-adb]
set -euo pipefail
cd "$(dirname "$0")/.."
SERIAL="${1:-${SERIAL:-}}"
A=(adb); [ -n "$SERIAL" ] && A+=(-s "$SERIAL")

echo "PERINGATAN: menulis partisi bootloader. Salah build bisa bootloop tanpa KDZ."
read -r -p "Ketik LANJUT untuk terus: " ans
[ "$ans" = "LANJUT" ] || { echo dibatalkan; exit 1; }

"${A[@]}" push files/aboot-eng-dirtysanta.img /data/local/tmp/aboot-eng.img
"${A[@]}" shell 'cd /data/local/tmp && ./su -c "dd if=/data/local/tmp/aboot-eng.img of=/dev/block/bootdevice/by-name/aboot bs=4096; sync"'
"${A[@]}" shell 'cd /data/local/tmp && ./su -c "dd if=/data/local/tmp/aboot-eng.img of=/dev/block/bootdevice/by-name/abootbak bs=4096; sync"'
"${A[@]}" shell 'cd /data/local/tmp && ./su -c "dd if=/dev/block/bootdevice/by-name/aboot bs=4096 2>/dev/null | sha256sum"'
"${A[@]}" reboot
echo "selesai. Tunggu 30-60 dtk lalu cek: adb devices (serial jadi LGUS996...)"
