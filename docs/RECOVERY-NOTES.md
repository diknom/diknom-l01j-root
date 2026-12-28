# Recovery notes — LG L-01J (elsa_dcm_jp) root experiment

Catatan lapangan dari percobaan nyata (Des 2026) pada L-01J build `LGL01JAT-00-V20f-DCM-JP-JUL-17-2019+0`.

## Peta partisi (by-name)

```
/dev/block/bootdevice/by-name/ ← /dev/block/sdX
aboot        sde6    2 MiB      bootloader (LK) — DIGANTI eng DirtySanta
abootbak     sde7    2 MiB      backup aboot — ikut diganti
boot         sde1    41 MiB     kernel+ramdisk — dipatch Magisk
recovery     sde2    42.4 MiB   TWRP us996
laf          sda1    50 MiB     download mode
devinfo      sdb6    1 MiB
system       sda15   ~2.93 GiB  dm-verity -> /dev/block/dm-0 (ro)
userdata     (dm-1)  ~23 GiB    /data
```

Cek ukuran partisi: `cat /sys/class/block/sde6/size` (blok 512 B).

## Yang gagal / tidak bisa (dan kenapa)

| percobaan | hasil | sebab |
|---|---|---|
| `mount -o remount,rw /system` | `Device or resource busy` | /system = dm-verity (dm-0), read-only |
| `touch /system/xbin/xxx` | Read-only file system | idem |
| `adb disable-verity` | `only works for userdebug builds` | build user |
| `fastboot oem unlock` dkk | tidak ada jalur | `sys.oem_unlock_allowed=0`, situs unlock LG mati |
| `fastboot reboot recovery` | diabaikan → boot Android | aboot LG mengabaikan argumen recovery; lalu system reset recovery ke stock |
| DirtySanta klasik | tak bisa | butuh downgrade Nougat 2016 (KDZ tidak tersedia utk L-01J) |
| `dd bs=1M` | gagal (kosong) | toybox dd Android 8 tak terima `1M` → pakai `bs=4096` |
| `pkill -f "<pola>"` saat pola ada di command line sendiri | shell ikut terbunuh | pakai `pkill -x` / PID |
| `scp` VPS→lokal | 0 B / macet | pakai `ssh host 'cat file.gz' > file.gz` |
| Magisk APK terpotong di `/tmp/magisk.zip` | `Zip file is corrupt!` | unduhan tak lengkap; cek ukuran dulu |

## Yang berhasil

1. `su98` (CVE-2019-2215, offset waitqueue `0x98`) → `uid=0` per-proses (context shell → lalu `magisk` setelah patch).
   Kadang perlu beberapa percobaan (race).
2. `dd` eng aboot DirtySanta ke `aboot` + `abootbak` (2× 2 MiB) → reboot OK; serial adb jadi `LGUS996…`;
   `ro.boot.verifiedbootstate` jadi `red`; `veritymode` tetap `enforcing`.
3. `fastboot flash recovery twrp-3.7.0_9-0-us996.img` diterima (walau `getvar unlocked:no`).
4. Karena `fastboot reboot recovery` tidak jalan: TWRP di-dd via su (root) ke `recovery`, lalu `su -c "reboot recovery"`
   (menulis BCB di /misc) → langsung masuk TWRP.
5. `adb shell twrp install /tmp/magisk.zip` (Magisk 26.4) → patch ramdisk + vbmeta di boot (`/dev/block/sde1`).
6. Reboot → install Magisk app → alur "Perlu penyiapan tambahan" → *Langsung pasang (Disarankan)* → restart →
   tab Superuser → aktifkan `[SharedUID] Shell / com.android.shell` → `su -c id` = `uid=0(root)` `u:r:magisk:s0`.
7. Setelah patch Magisk, recovery tetap TWRP (sha partisi recovery masih sama dengan image TWRP).

## Fakta pengaman device (sebelum eksperimen)

```
ro.boot.flash.locked=1         ro.boot.verifiedbootstate=green
ro.boot.veritymode=enforcing   ro.debuggable=0   ro.build.type=user
sys.oem_unlock_allowed=0 (ada tapi 0)   getenforce=Enforcing
uname: 3.18.71-perf+ #1 SMP PREEMPT Wed Jul 17 10:45:54 KST 2019 aarch64
security patch: 2019-07-01
```

CVE-2019-2215 (binder UAF) fixed di Android Security Bulletin **Oktober 2019** → build Juli 2019 masih rentan.

## Kalau bootloop

- L-01J tidak punya KDZ publik (docomo hanya distribusi OTA/FOTA). Tidak ada cara flash balik lewat LGUP.
- Satu-satunya pintu: EDL (Qualcomm 9008) lewat QFIL/edl.py — firehose programmer untuk msm8996 bisa dicoba,
  tapi **belum diverifikasi** untuk L-01J. Karena itu backup partisi (langkah 2 README) sudah disiapkan
  (aboot, abootbak, boot, laf, devinfo, recovery) — kalau suatu saat EDL tersedia, restore dari log ini bisa dimulai.
- Data pengguna (foto, dsb) tidak tersentuh oleh langkah-langkah ini sampai tahap TWRP; Magisk "keep forceencrypt" mempertahankan enkripsi.

## Catatan lain

- `su -c "setenforce 0"` berhasil (Permissive sampai reboot / bisa dibalik `setenforce 1`), tapi tidak diperlukan.
- Setelah Magisk aktif, `su` Magisk yang dipakai; file `/data/local/tmp/su` (su98) masih ada sebagai cadangan.
- TWRP us996 cocok dengan panel L-01J (layar & sentuh bekerja).
- `fastboot getvar all` setelah eng aboot: `variant: msm8996 32GB`, `secure: yes`, `unlocked: no` — tapi flash tetap diterima.
