#!/usr/bin/env bash
# Langkah 2: backup partisi penting ke ./backup (butuh root sementara langkah 1).
# Pakai: ./scripts/02-backup-parts.sh [serial-adb]
set -euo pipefail
cd "$(dirname "$0")/.."
SERIAL="${1:-${SERIAL:-}}"
A=(adb); [ -n "$SERIAL" ] && A+=(-s "$SERIAL")
PARTS=(aboot abootbak boot laf devinfo recovery)

"${A[@]}" shell 'cd /data/local/tmp && mkdir -p parts'
for p in "${PARTS[@]}"; do
  "${A[@]}" shell "cd /data/local/tmp && ./su -c 'dd if=/dev/block/bootdevice/by-name/$p of=/data/local/tmp/parts/$p.img bs=4096 2>/dev/null'"
done
mkdir -p backup
for p in "${PARTS[@]}"; do
  "${A[@]}" pull "/data/local/tmp/parts/$p.img" "backup/$p.img" >/dev/null
done
"${A[@]}" shell 'cd /data/local/tmp/parts && sha256sum *.img' | tee backup/SHA256SUMS.txt
ls -la backup
