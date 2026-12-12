# SportHub — Frontend (Flutter)

Aplikasi klien **SportHub**: pemesanan lapangan, sewa perlengkapan, E-Ticket QR, radar komunitas berbasis GPS, papan tantangan (cari lawan dan mabar), serta dashboard pengelola venue. Dibangun dengan **Flutter** (Android dan Web) dan terhubung ke REST API pada folder [`../../backend`](../../backend).

## Fitur

**Pemain**
- Daftar dan masuk dengan email dan kata sandi, atur olahraga favorit dan level bermain.
- Beranda dengan kota hasil deteksi GPS, jadwal terdekat, dan lapangan terdekat.
- Cari dan filter lapangan; detail venue dengan pilihan tanggal, jam, dan sewa perlengkapan.
- Pemesanan dengan E-Ticket berkode QR (`SH-XXXX`), simulasi check-in, dan pembatalan.
- Radar komunitas pada peta (radius 3 km) dan obrolan komunitas.
- Papan tantangan: cari lawan (sparring 1 lawan 1) dan cari rekan (mabar), dengan obrolan khusus peserta.

**Pengelola venue**
- Dashboard KPI dan grafik pendapatan dengan filter periode.
- Tambah lapangan dengan pencarian alamat (geocoding) atau GPS.
- Verifikasi check-in pemain dengan memasukkan kode tiket.

> Pembayaran hanya simulasi (belum ada payment gateway).

## Teknologi

| Kebutuhan | Pustaka |
|---|---|
| State management | `flutter_riverpod` |
| Navigasi | `go_router` |
| HTTP client | `dio` |
| Penyimpanan token | `flutter_secure_storage` |
| Lokasi / GPS | `geolocator` |
| Peta | `flutter_map`, `latlong2` (tile OpenStreetMap) |
| QR E-Ticket | `qr_flutter` |
| Tampilan | `google_fonts`, `intl` |

Layanan eksternal: OpenStreetMap Nominatim (geocoding), tile OpenStreetMap, dan Google Maps Embed (pratinjau lokasi pada form tambah lapangan).

## Prasyarat

- Flutter SDK dengan Dart `>=3.2.0 <4.0.0`
- Backend SportHub sudah berjalan (lihat [README backend](../../backend/README.md))
- Android Studio / emulator Android, atau peramban Chrome untuk mode Web

Cek lingkungan dengan `flutter doctor`.

## Struktur Folder

```
lib/
├── main.dart
├── core/
│   ├── constants/        # warna dan tipografi
│   ├── network/          # api_client.dart (Dio + interceptor JWT)
│   ├── providers/        # app_state_provider.dart (Riverpod)
│   ├── router/           # app_router.dart (go_router)
│   ├── services/         # location_service.dart (GPS)
│   └── utils/            # format mata uang, transisi
├── features/
│   ├── auth/             # onboarding, login, registrasi
│   ├── home/             # beranda
│   ├── booking/          # daftar venue, detail, E-Ticket
│   ├── community/        # radar, obrolan, buat komunitas
│   ├── challenge/        # papan tantangan, obrolan, buat tantangan
│   ├── profile/          # profil pemain
│   └── admin/            # dashboard pengelola venue
└── shared/widgets/       # main_scaffold.dart (navigasi bawah)
```

## Menjalankan

1. Jalankan backend lebih dulu (default `http://localhost:5000`).
2. Pasang dependensi:

   ```bash
   cd frontend/sporthub
   flutter pub get
   ```

3. Jalankan aplikasi:

   ```bash
   flutter run -d chrome      # Web
   flutter run                # Emulator / perangkat Android
   ```

### Alamat API

Alamat API dipilih otomatis di `lib/core/network/api_client.dart`:

| Platform | Base URL |
|---|---|
| Web (Chrome) | `http://localhost:5000/api/v1` |
| Emulator Android | `http://10.0.2.2:5000/api/v1` |

Untuk **HP fisik**, ubah `baseUrl` ke alamat IP komputer di jaringan yang sama, misalnya `http://192.168.1.10:5000/api/v1`, dan pastikan firewall mengizinkan port 5000.

## Akun Pengujian

Tidak ada akun bawaan. Buat lewat layar **Daftar**:

- pilih peran **Pemain** untuk akun pemain, atau
- pilih peran **Pengelola Venue** untuk akun pengelola (akan masuk ke dashboard admin).

## Izin dan Catatan Platform

- **Lokasi:** `ACCESS_FINE_LOCATION` dan `ACCESS_COARSE_LOCATION` sudah dideklarasikan di Android. Jika izin atau layanan lokasi ditolak, aplikasi memakai lokasi bawaan Surabaya.
- **Internet pada build rilis Android:** izin `INTERNET` saat ini hanya ada pada manifest `debug` dan `profile`. Sebelum membuat build rilis, tambahkan `<uses-permission android:name="android.permission.INTERNET"/>` pada `android/app/src/main/AndroidManifest.xml`.
- **HTTP non-HTTPS:** jika muncul error *cleartext HTTP traffic not permitted* di Android, tambahkan `android:usesCleartextTraffic="true"` pada tag `<application>` (hanya untuk development).
- **Token:** JWT disimpan dengan `flutter_secure_storage` dan dikirim otomatis pada header `Authorization` oleh interceptor Dio.

## Pengujian

```bash
flutter test
```

Saat ini hanya tersedia berkas uji bawaan (`test/widget_test.dart`); belum ada pengujian otomatis untuk fitur aplikasi.

## Pemecahan Masalah

| Masalah | Penyebab / solusi |
|---|---|
| `Connection refused` / timeout | Backend belum jalan, atau alamat API tidak sesuai platform (lihat tabel Alamat API) |
| Data lapangan kosong | Database belum diisi data venue; tambahkan lewat akun pengelola atau seed |
| Lokasi selalu Surabaya | Izin lokasi ditolak atau GPS mati; aktifkan izin lokasi |
| Gagal login di Web | Pastikan backend memakai CORS aktif (sudah aktif secara default) dan port 5000 tidak dipakai aplikasi lain |

## Terkait

- Backend dan dokumentasi endpoint: [`../../backend/README.md`](../../backend/README.md)
