# LG V20 PRO L-01J Root

Root permanen LG **V20 PRO L-01J** (docomo, `elsa_dcm_jp`, Snapdragon 820, Android 8.0) — panduan & bahan lengkap.
Mengubah HP dari bootloader terkunci + dm-verity jadi **root permanen Magisk** — tanpa situs unlock LG (sudah mati).

Diuji dan berhasil pada (Des 2026):

| item | nilai |
|---|---|
| Model | LG L-01J (docomo) / V20 PRO |
| Build | `LGL01JAT-00-V20f-DCM-JP-JUL-17-2019+0` (Android 8.0.0, SDK 26) |
| Kernel | `3.18.71-perf+` (`#1 SMP PREEMPT Wed Jul 17 10:45:54 KST 2019`, aarch64) |
| Security patch | `2019-07-01` |
| Hasil | Magisk 26.4 (26400) + TWRP 3.7.0_9-0 us996, `su` → `uid=0(root)` `u:r:magisk:s0` |

> **PERINGATAN.** Proses ini menulis partisi bootloader (`aboot`, `abootbak`) dan boot.
> Kalau gagal → **bootloop**, dan karena L-01J **tidak punya KDZ publik**, pemulihan hanya lewat EDL (Qualcomm 9008) —
> belum tentu tersedia. Sudah diuji di build di atas; **jangan** coba di model lain (V20 varian lain punya risiko ARB/box sendiri).
> Backup partisi (langkah 2) wajib sebelum lanjut.

---

## Kenapa dulu susah: dua tahap "kunci → buka pintu"

1. **Tahap A — root sementara (CVE-2019-2215 "Bad Binder").**
   - Bootloader terkunci (`ro.boot.flash.locked=1`, `ro.boot.verifiedbootstate=green`, `sys.oem_unlock_allowed=0`), situs unlock LG sudah ditutup → tidak ada jalur resmi.
   - `/system` diproteksi dm-verity (`androidboot.veritymode=enforcing`), build `user` → `adb disable-verity` ditolak; `/system` tidak bisa di-remount rw.
   - Kernel 3.18.71-perf+ (patch 2019-07-01) masih rentan **CVE-2019-2215** (binder UAF; fix Android baru rilis Oktober 2019).
     Public exploit `su98` (port untuk LG V20, `WAITQUEUE_OFFSET 0x98`) jalan di L-01J dan memberi `uid=0` per-proses dari `adb shell` — cukup untuk `dd` partisi.
2. **Tahap B — DirtySanta eng bootloader → fastboot → TWRP → Magisk.**
   - Dengan root sementara, partisi `aboot`/`abootbak` ditimpa **engineering bootloader DirtySanta** (LG V20, 2 MiB).
     Kuncinya: LG memakai **RSA key yang sama di hampir semua varian V20**, jadi aboot US996 diterima aboot L-01J.
   - Eng aboot tidak memverifikasi tanda tangan → `fastboot flash` diterima (walau `fastboot getvar unlocked` bilang `no`),
     lalu flasah TWRP **us996**, lalu **Magisk** dari TWRP.
   - Hasil: serial adb/fastboot berubah jadi `LGUS996…` (normal, itu identitas aboot US996), `verifiedbootstate=red`, perangkat tetap boot Oreo normal.

Metode lama (DirtySanta klasik) tidak bisa dipakai karena butuh downgrade ke firmware Nougat 2016 + ARB 0, sementara L-01J tidak punya KDZ publik.

---

## Isi repo

```
files/
  aboot-eng-dirtysanta.img     DirtySanta engineering bootloader LG V20 (2 MiB)
  su98                         exploit CVE-2019-2215 (aarch64) — binary siap pakai
  SHA256SUMS
src/                           sumber exploit (su98.c, poc98.c, Makefile, LICENSE GPLv3, README asli)
scripts/                       skrip bantu (opsional)
docs/RECOVERY-NOTES.md         catatan partisi, peta block device, hal-hal gagal/berhasil
```

File besar ada di **GitHub Releases repo ini (tag `v1.0`)**:

```
twrp-3.7.0_9-0-us996.img     TWRP resmi us996 3.7.0_9-0 (25.5 MB)
Magisk-v26.4.apk             Magisk v26.4 (12.5 MB; bisa juga di-rename .zip untuk TWRP)
```

Kalau aset Release tidak bisa diunduh, ambil dari sumber resmi:
`https://dl.twrp.me/us996/` dan `https://github.com/topjohnwu/Magisk/releases/tag/v26.4`.

Version hash:

```
64b75de1b5eda75b099371be8bb6036944c92503bb33659061e8d67d358b5a25  aboot-eng-dirtysanta.img
8ae40b3b61e9a3d72d0925bcf253219e300ac36ccf7149e364b571f3651aef79  twrp-3.7.0_9-0-us996.img   (Release v1.0)
543a96fe26c012d99baf3a3aa5a97b80508d67cc641af7c12ce9f7b226b2b889  Magisk-v26.4.apk           (Release v1.0)
e30b959bf547d7c68318f07a6c8042c2ba93181abcfb6c356b1721517177c589  su98
```

---

## Persiapan

- PC Linux/macOS dengan `adb` + `fastboot` (atau WSL; Windows: perintah setara).
- Kabel USB **data** (bukan charge-only), baterai > 60 %, USB debugging aktif.
- Matikan semua mirror/HP lain dari adb; sebut serial dengan `-s`.

```bash
adb devices -l
# contoh: <serial>  device  product:elsa_dcm_jp model:L_01J device:L-01J
export SERIAL=<serial>
```

> Kalau `adb devices` kosong/`unauthorized` — cabut-colok lagi, setujui dialog RSA di HP.

---

## Langkah 1 — root sementara (CVE-2019-2215)

```bash
adb -s $SERIAL push files/su98 /data/local/tmp/su98
adb -s $SERIAL shell 'chmod 755 /data/local/tmp/su98; cd /data/local/tmp && ./su98 -c "id"'
```

Harus keluar:

```
uid=0(root) gid=0(root) groups=0(root),1004(input),... context=u:r:shell:s0
```

- `su98` bisa gagal sekali ("failed ..."), ulangi sampai 3–5 kali (race).
- Supaya gampang: `adb shell 'cd /data/local/tmp && cp su98 su && chmod 755 su'` → selanjutnya `./su -c "perintah"`.
- `./su -c "setenforce 0"` juga bisa (SELinux jadi Permissive) — tidak wajib.
- Kernel sudah dipatch (patch ≥ 2019-10) → exploit gagal; **jangan lanjut**.

Semua langkah berikutnya pakai `./su -c` ini.

---

## Langkah 2 — backup partisi (WAJIB sebelum nulis apa pun)

```bash
adb -s $SERIAL shell 'cd /data/local/tmp && mkdir -p parts && for p in aboot abootbak boot laf devinfo recovery; do ./su -c "dd if=/dev/block/bootdevice/by-name/$p of=/data/local/tmp/parts/$p.img bs=4096" ; done'

mkdir -p backup && for p in aboot abootbak boot laf devinfo recovery; do
  adb -s $SERIAL pull /data/local/tmp/parts/$p.img backup/
done
ls -la backup
```

Catatan:
- `bs=1M` ditolak `dd` toybox Android 8 → pakai `bs=4096`.
- Ukuran partisi di L-01J (sector 512 B): `aboot` 2 MiB (`sde6`), `abootbak` 2 MiB (`sde7`), `boot` 41 MiB (`sde1`),
  `recovery` 42.4 MiB (`sde2`), `laf` 50 MiB (`sda1`), `devinfo` 1 MiB (`sdb6`).
- Simpan `backup/` di tempat aman; jangan dihapus.

---

## Langkah 3 — flash DirtySanta eng bootloader

```bash
adb -s $SERIAL push files/aboot-eng-dirtysanta.img /data/local/tmp/aboot-eng.img

adb -s $SERIAL shell 'cd /data/local/tmp && ./su -c "dd if=/data/local/tmp/aboot-eng.img of=/dev/block/bootdevice/by-name/aboot bs=4096; sync"'
adb -s $SERIAL shell 'cd /data/local/tmp && ./su -c "dd if=/data/local/tmp/aboot-eng.img of=/dev/block/bootdevice/by-name/abootbak bs=4096; sync"'

adb -s $SERIAL reboot
```

Cek ulang setelah boot (± 30–60 dtk):

```bash
adb devices -l          # serial sekarang LGUS996… (bukan DS… lagi) — normal
adb shell getprop ro.boot.verifiedbootstate   # red
adb shell getprop ro.boot.veritymode          # enforcing (tetap)
```

Kalau mesin tidak bangun dalam 2–3 menit → **bootloop** (lihat Recovery Notes).

---

## Langkah 4 — TWRP

```bash
adb -s $SERIAL reboot bootloader
fastboot devices                  # LGUS996…  fastboot
fastboot flash recovery files/twrp-3.7.0_9-0-us996.img
```

Penting: di LG aboot, argumen `recovery` pada `fastboot reboot recovery` **diabaikan** → HP balik ke Android,
dan stock system akan **mengembalikan stock recovery** saat boot. Jadi jalurnya:

```bash
fastboot reboot        # balik ke Android dulu
# tunggu Android boot, lalu:
adb -s $SERIAL push files/twrp-3.7.0_9-0-us996.img /data/local/tmp/twrp.img
adb -s $SERIAL shell 'cd /data/local/tmp && ./su -c "dd if=/data/local/tmp/twrp.img of=/dev/block/bootdevice/by-name/recovery bs=4096; sync; reboot recovery"'
```

Tunggu ± 20 dtk lalu:

```bash
adb devices        # <serial>  recovery   → TWRP aktif
adb shell getprop ro.twrp.version   # 3.7.0_9-0
```

(Alternatif: dari fastboot setelah `fastboot flash recovery`, langsung masuk TWRP dengan kombinasi tombol:
power off → tahan **Vol−** + tekan Power → layar factory reset → pilih Yes → TWRP. Metode `reboot recovery` di atas lebih mudah.)

---

## Langkah 5 — Magisk dari TWRP

```bash
adb -s $SERIAL push files/Magisk-v26.4.apk /tmp/magisk.zip
adb -s $SERIAL shell 'twrp install /tmp/magisk.zip'
```

Output penting yang harus muncul:

```
- Target image: /dev/block/sde1
- Stock boot image detected
- Patching ramdisk
- Patch fstab in boot image kernel_dtb
- Flashing new boot image
- Done
```

(Filenya harus utuh — unduhan terpotong akan gagal `Zip file is corrupt!`.)

```bash
adb -s $SERIAL reboot
```

---

## Langkah 6 — selesaikan di aplikasi Magisk

```bash
adb -s $SERIAL install -r files/Magisk-v26.4.apk
```

Buka aplikasi **Magisk**:

1. Muncul dialog "Perlu penyiapan tambahan" → **OK**
2. Layar **Pasang** → pilih **Langsung pasang (Disarankan)** → **MULAI**
3. Tunggu sampai `All done!` → **Mulai ulang** (HP reboot)

Setelah boot:

4. Buka Magisk → tab **Superuser** → aktifkan switch **"[SharedUID] Shell" / `com.android.shell`** (default-nya NONAKTIF)

Verifikasi:

```bash
adb shell su -c id
# uid=0(root) gid=0(root) ... context=u:r:magisk:s0

adb shell su -c magisk -V      # 26400
adb shell getenforce           # Enforcing
```

Reboot sekali lagi untuk memastikan permanen — jalankan `adb shell su -c id` lagi.

---

## Verifikasi & hasil akhir

| cek | hasil yang benar |
|---|---|
| `adb shell su -c id` | `uid=0(root)` `context=u:r:magisk:s0` |
| `adb shell su -c magisk -V` | `26400` |
| `adb shell getprop ro.boot.verifiedbootstate` | `red` |
| `adb shell getenforce` | `Enforcing` |
| recovery | TWRP 3.7.0_9-0 us996 (tetap ada setelah patch Magisk) |
| Magisk app | "Terpasang 26.4 (26400)" |

---

## Hal yang jangan dilakukan

- **Jangan** menulis ke `/system` — dm-verity enforcing; cukup Magisk (systemless).
- **Jangan** flash `boot`/`aboot`/`recovery` dari image model lain selain yang di repo ini (kecuali paham benar).
- **Jangan** `fastboot oem lock` / kunci ulang.
- **Jangan** pakai versi Magisk selain 26.4 untuk langkah awal (yang diuji). Upgrade lewat aplikasi setelah root.
- **Jangan** pakai `adb disable-verity` — ditolak di build user.
- SuperSU (Chainfire) sudah discontinued sejak 2017 & tidak dipakai di sini — Magisk adalah manajer root-nya.

---

## Kalau gagal / bootloop (lihat `docs/RECOVERY-NOTES.md`)

- Bootloop setelah langkah 3: tidak ada KDZ publik untuk L-01J; satu-satunya jalan adalah EDL (Qualcomm 9008) — belum ada panduan tervalidasi.
  Karena itu backup partisi langkah 2 penting, dan keputusan lanjut adalah risiko sendiri.
- TWRP kembali ke stock setelah reboot ke Android: ulangi langkah 4 (dd TWRP + `reboot recovery`).
- Magisk app minta "penyiapan tambahan" terus: pastikan `magiskd` jalan (`getprop` / `ps -A | grep magisk`), lalu ulangi Instal → Langsung pasang.

---

## Kredit & lisensi

- Exploit: [enceka/cve-2019-2215-3.18](https://github.com/enceka/cve-2019-2215-3.18) (GPLv3) — port `su98` berdasarkan PoC CVE-2019-2215 (Project Zero / Maddie Stone).
- DirtySanta `v20-root.zip` — me2151 (XDA) dan kontributor DirtySanta.
- TWRP — Team Win Recovery Project (us996 3.7.0_9-0, dari `dl.twrp.me/us996`).
- Magisk — topjohnwu.
- Thread referensi: XDA "Root with CVE-2019-2215?" (penggunaan exploit untuk `dd` aboot), "DirtySanta bootloader unlock and Root guide", "DirtySanta eng aboot works on oreo".
- `aboot-eng-dirtysanta.img` adalah image firmware LG V20 (proprietary, dari paket DirtySanta); `twrp` (GPLv3), `Magisk` (GPLv3), `su98` (GPLv3).
- Repo ini tidak berafiliasi dengan LG / docomo. Dipakai hanya untuk perangkat milik sendiri.

---

## English quick summary

LG L-01J (docomo V20 Pro, `elsa_dcm_jp`, Android 8.0, kernel `3.18.71-perf+`, patch 2019-07-01) has a locked bootloader and no public KDZ,
but the kernel is still vulnerable to **CVE-2019-2215**. The public `su98` exploit (LG V20 offsets) gives a root shell over adb.
With that root you `dd` the DirtySanta engineering `aboot` (LG uses the same RSA key across V20 variants) → fastboot works →
flash TWRP `us996` (note: LG ignores `fastboot reboot recovery`; dd TWRP + `reboot recovery` instead) → flash Magisk 26.4 in TWRP →
finish the Magisk app "additional setup" → allow "Shell" in Superuser. Result: permanent root (Magisk 26.4, `su` uid 0).

Files + hashes are in `files/`. Same-step commands are in the Indonesian sections above (Step 1–6).
