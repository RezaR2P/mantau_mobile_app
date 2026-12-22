# Mantau

Aplikasi mobile pelacak kendaraan GPS. Mantau menampilkan posisi kendaraan
secara langsung di peta, riwayat perjalanan, dan status perangkat pelacak
(ESP32 + modul GPS) yang terhubung ke backend Mantau.

## Fitur

- **Beranda** — ringkasan armada dengan bagian "Perlu perhatian" dan
  "Kejadian terakhir".
- **Peta langsung** — marker kendaraan dengan panah arah gerak dan label
  plat nomor, basemap OpenFreeMap Liberty (atribusi OpenStreetMap/
  OpenFreeMap wajib tetap tampil sesuai lisensi data).
- **Riwayat perjalanan** — daftar perjalanan dan garis rute di peta.
- **Perangkat** — pengelolaan perangkat pelacak dan kendaraan.
- **Notifikasi** — kejadian masuk/keluar area dan status perangkat.

Desain memakai bahasa visual "Instrumen": aksen biru, panel datar
berbingkai, label kapital, angka tabular. Warna status hanya untuk
status (hijau berarti kendaraan bergerak).

## Teknologi

- Flutter (Dart SDK ^3.13.5), mode terang.
- Backend: Express + MySQL (`mantau_backend`), API di
  `https://api.ezaa.me/v1`.
- Firmware perangkat: ESP32 + GPS NEO-6M (`mantau_firmware`), dengan
  antrean offline di LittleFS.

## Menjalankan

```bash
flutter pub get
flutter run
```

## Pemeriksaan

```bash
flutter analyze
flutter test
```

Keduanya juga berjalan otomatis di GitHub Actions setiap push ke `main`
dan setiap pull request (`.github/workflows/ci.yml`).
