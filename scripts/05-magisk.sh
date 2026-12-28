#!/usr/bin/env bash
# Langkah 5: flash Magisk 26.4 dari TWRP (device harus dalam mode recovery/TWRP).
# Pakai: ./scripts/05-magisk.sh [serial-adb]
set -euo pipefail
cd "$(dirname "$0")/.."
SERIAL="${1:-${SERIAL:-}}"
A=(adb); [ -n "$SERIAL" ] && A+=(-s "$SERIAL")

"${A[@]}" push files/Magisk-v26.4.apk /tmp/magisk.zip
"${A[@]}" shell 'twrp install /tmp/magisk.zip'
"${A[@]}" reboot
echo "Tunggu Android boot, lalu:"
echo "  adb install -r files/Magisk-v26.4.apk"
echo "  buka Magisk -> dialog 'Perlu penyiapan tambahan' -> OK -> 'Langsung pasang (Disarankan)' -> MULAI -> 'Mulai ulang'"
echo "  setelah boot: tab Superuser -> aktifkan switch '[SharedUID] Shell / com.android.shell'"
echo "  verifikasi: adb shell su -c id"
