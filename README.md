# Workshop Management System

Aplikasi desktop offline untuk pencatatan servis kendaraan bengkel dengan arsitektur `Provider + Repository + Drift + SQLite`.

## Fitur Utama

- Dashboard statistik dan servis terbaru
- Master kendaraan dan detail riwayat servis
- Pencatatan servis dengan banyak item pekerjaan
- Riwayat servis dengan filter
- Backup database manual
- Restore database dengan konfirmasi
- Export CSV ke folder lokal

## Struktur Data Portable

Semua data disimpan relatif terhadap folder aplikasi:

- `data/workshop.db`
- `data/backups/`
- `data/exports/`
- `data/logs/`

Ini berarti aplikasi dapat dipindahkan sebagai satu folder tanpa instalasi database terpisah.

## Menjalankan Aplikasi

1. Pastikan Flutter desktop untuk Windows sudah aktif.
2. Jalankan:

```powershell
flutter pub get
flutter run -d windows
```

## Build Windows Release

```powershell
flutter build windows --release
```

Hasil build standar Flutter akan berada di:

```text
build/windows/x64/runner/Release/
```

## Membuat Paket Portable

Gunakan script berikut untuk membuat folder distribusi portable lengkap dengan direktori data kosong:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\create_portable_release.ps1
```

Output akan dibuat di:

```text
dist/Workshop Management System/
```

Isi paket portable:

- file `.exe` dan dependency hasil build release
- `data/backups/`
- `data/exports/`
- `data/logs/`
- `README.md`

## Backup Data

1. Buka menu `Backup`.
2. Klik `Buat Backup`.
3. File backup akan disimpan ke `data/backups/` dengan nama bertimestamp.

Catatan:

- Setiap backup membuat file baru.
- Backup lama tidak ditimpa otomatis.

## Restore Data

1. Buka menu `Backup`.
2. Pilih file backup yang ingin dipakai.
3. Klik `Restore`.
4. Konfirmasi proses restore.

Perilaku restore:

- database aktif akan diganti dengan file backup yang dipilih
- aplikasi perlu dijalankan ulang setelah restore selesai

## Export CSV

1. Buka menu `Pengaturan`.
2. Klik `Export Semua CSV`.
3. File export akan dibuat di `data/exports/`.

File yang dihasilkan:

- `kendaraan-<timestamp>.csv`
- `servis-<timestamp>.csv`
- `item-servis-<timestamp>.csv`

## Metadata Aplikasi

- Nama: `Workshop Management System`
- Versi: `1.0.0`

## Catatan Penggunaan

- Aplikasi bersifat single-user dan offline.
- Jangan menghapus folder `data/` jika ingin mempertahankan database, backup, dan hasil export.
