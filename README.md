# 🏟️ SportHub — Platform Pemesanan Lapangan Olahraga, Matchmaking Komunitas & Admin Venue

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Node.js](https://img.shields.io/badge/Node.js-18%2B-339933?logo=nodedotjs&logoColor=white)](https://nodejs.org)
[![Express.js](https://img.shields.io/badge/Express.js-REST%20API-000000?logo=express&logoColor=white)](https://expressjs.com)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-14%2B-4169E1?logo=postgresql&logoColor=white)](https://www.postgresql.org)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20Web-FF5722)](#)

> **Pengembang:** Muhamad Affan Malakaini  
> **NIM:** 24051214177

**SportHub** adalah aplikasi *multi-platform* (Android & Web) yang menggabungkan sistem reservasi (*booking*) sarana olahraga secara *real-time*, pemetaan jarak lapangan berbasis GPS, radar komunitas lokal, papan tantangan (*matchmaking*) *sparring* 1-lawan-1 maupun sesi bermain bersama (*mabar*), serta **Dashboard Admin Pengelola Lapangan** dengan *auto-geocoding* wilayah dan verifikasi *check-in* E-Ticket dalam satu ekosistem terpadu.

---

## 📋 Daftar Isi
1. [Latar Belakang & Solusi](#-latar-belakang--solusi)
2. [Fitur Lengkap](#-fitur-lengkap)
3. [Arsitektur Sistem & Tech Stack](#-arsitektur-sistem--tech-stack)
4. [Struktur Proyek](#-struktur-proyek)
5. [Skema Database & Seed Data PostgreSQL](#-skema-database--seed-data-postgresql)
6. [Instalasi & Menjalankan Aplikasi](#-instalasi--menjalankan-aplikasi)
7. [Dokumentasi REST API Lengkap](#-dokumentasi-rest-api-lengkap)
8. [Skenario Pengujian Konkurensi & Keamanan](#-skenario-pengujian-konkurensi--keamanan)
9. [Troubleshooting Umum](#-troubleshooting-umum)
10. [Identitas Pengembang](#-identitas-pengembang)

---

## 🎯 Latar Belakang & Solusi

### Permasalahan
1. **Pemesanan Manual & Bentrok Jadwal:** Banyak pengelola lapangan olahraga masih mencatat jadwal melalui pesan singkat sehingga rentan terjadi keterlambatan konfirmasi maupun pemesanan ganda (*double-booking*).
2. **Kesulitan Mencari Lawan & Rekan Main:** Pegiat olahraga amatir sering kesulitan mencari tim lawan tanding (*sparring*) dengan jadwal dan level kemampuan yang seimbang, atau kekurangan peserta untuk patungan menyewa lapangan (*open play/mabar*).
3. **Pengelolaan Venue & Validasi Tiket Terpisah:** Pengelola lapangan membutuhkan pencatatan lokasi GOR yang akurat di peta, verifikasi tiket masuk pemain di lokasi, serta rekapitulasi pendapatan harian/mingguan secara otomatis.

### Solusi yang Ditawarkan SportHub
- **Reservasi Real-Time Anti-Bentrok:** Validasi jadwal langsung di level database PostgreSQL (*case-insensitive* pada nama venue, tanggal, dan slot jam) untuk mencegah pemesanan ganda.
- **Location-Aware Discovery & Auto-Geocoding:** Menghitung jarak lapangan secara otomatis menggunakan koordinat GPS dan formula **Haversine**, serta mendukung pencarian wilayah otomatis melalui **OpenStreetMap Nominatim** dan preview **Google Maps**.
- **Integrated Matchmaking & Private Chat:** Sistem tantangan 1-vs-1 eksklusif dan mabar multi-pemain yang langsung membuka ruang obrolan terproteksi bagi peserta pertandingan.
- **Venue Admin Dashboard:** Panel khusus pengelola lapangan untuk mendaftarkan GOR baru dengan titik peta otomatis, memverifikasi kode tiket (`SH-XXXX`) saat pemain tiba (*check-in*), dan memantau grafik pendapatan *real-time*.

---

## ✨ Fitur Lengkap

### 1. 🔐 Autentikasi & Manajemen Profil (Pemain & Pengelola Venue)
- Registrasi akun baru dan login menggunakan email & kata sandi (`bcryptjs` password hashing) dengan dukungan peran **Pemain** maupun **Pengelola Lapangan (Admin)**.
- Autentikasi persisten berbasis **JWT (JSON Web Token)** yang disimpan aman pada klien.
- Pengaturan preferensi olahraga favorit (*Futsal, Badminton, Mini Soccer, Basket, Padel*) dan tingkat keahlian (*Pemula, Menengah, Kompetitif*).

### 2. 📍 Beranda Adaptif GPS & Pusat Notifikasi
- Deteksi kota dan koordinat GPS otomatis dengan tombol *refresh* lokasi.
- Kartu **Jadwal Terdekat** yang menampilkan reservasi aktif berikutnya lengkap dengan akses cepat ke E-Ticket QR.
- **Lonceng Notifikasi Aktivitas** dengan indikator *badge* merah untuk memantau tantangan yang sudah diterima, progres peserta mabar, dan tiket yang siap *check-in*.

### 3. 📅 Pemesanan Lapangan Dinamis, Peta Lokasi & E-Ticket QR
- **Pemilih Tanggal Dinamis:** Pilihan cepat 7 hari ke depan maupun kalender penuh (*Date Picker*) yang otomatis memperbarui ketersediaan slot jam pada tanggal terpilih.
- **Tampilan Peta Venue Interaktif:** Integrasi *Google Maps Embed* pada halaman detail venue sehingga pemain dapat langsung meninjau lokasi GOR.
- **Sewa Perlengkapan Tambahan:** Pilihan sewa bola, rompi tim, raket, atau *shuttlecock* dengan kontrol kuantitas dan kalkulasi total biaya otomatis.
- **E-Ticket QR Code:** Kode QR unik per transaksi (format `SH-XXXX`) yang dilengkapi fitur **Simulasi Check-In** (`booked` → `checked_in`) serta **Pembatalan Booking** (`cancelled`) yang otomatis membuka kembali slot jam untuk pengguna lain.
- **Riwayat Tiket Terpisah:** Filter tiket **Aktif** dan **Riwayat (Check-In / Batal)** pada halaman Profil.

### 4. 📡 Radar Komunitas Lokal (≤ 3 km)
- Mendeteksi komunitas olahraga aktif di sekitar pengguna berdasarkan radius jarak geografis.
- Membuat grup komunitas baru, bergabung ke komunitas sekitar, dan berdiskusi melalui **Ruang Chat Komunitas**.

### 5. ⚔️ Papan Tantangan (*Matchmaking*) & Chat Privat
- **Mode Cari Lawan (*Sparring* 1-vs-1):**
  - Bersifat eksklusif: hanya **1 pengguna pertama** yang dapat menerima tantangan (`status = matched`).
  - Status kartu otomatis berubah menjadi **"SUDAH ADA LAWANNYA"** sehingga tidak dapat diklaim oleh pihak ketiga.
  - Tombol **Chat Lawan** hanya terbuka bagi **pembuat tantangan** dan **lawan yang menerima** (dilindungi validasi API `403 Forbidden`).
- **Mode Cari Rekan (*Open Play / Mabar*):**
  - Mendukung kuota pemain dinamis (2 hingga 12 pemain).
  - Menampilkan daftar pemain yang sudah bergabung dan membuka **Chat Grup** bagi seluruh anggota sesi mabar tersebut.

### 6. 🏢 Dashboard Admin Pengelola Lapangan (*Venue Admin*)
- **Tambah Lapangan dengan Auto-Geocoding & Mini Maps:**
  - Pencarian nama jalan, kecamatan, atau nama GOR via **OpenStreetMap Nominatim** (*Forward Geocoding*) maupun deteksi **GPS perangkat** (*Reverse Geocoding*) yang otomatis mengisi kolom **Kota**, **Alamat Lengkap**, koordinat `lat`/`lng`, dan menampilkan preview **Google Maps** sebelum disimpan.
- **Verifikasi Check-In E-Ticket:** Input kode tiket (`SH-XXXX`) di meja resepsionis untuk memvalidasi kehadiran pemain (`booked` → `checked_in`).
- **Analitik KPI & Grafik Pendapatan Dinamis:** Kartu KPI (*Total Lapangan, Total Booking, Pemain Check-In, Pendapatan*), kurva tren *Revenue*, statistik bar booking harian, daftar *Lapangan Populer*, dan *Order List* dengan filter periode (`Today`, `Weekly`, `Monthly`).

---

## 🏗️ Arsitektur Sistem & Tech Stack

    ┌─────────────────────────────┐       HTTP / REST (JSON + JWT)       ┌─────────────────────────────┐
    │     Flutter Client App      │ ◄──────────────────────────────────► │   Node.js + Express API     │
    │   (Android & Web Browser)   │                                      │ (Auth, Booking, Social,Adm) │
    │                             │                                      │                             │
    │ • Riverpod State Management │                                      │ • JWT Middleware & Bcrypt   │
    │ • Dio HTTP Interceptor      │                                      │ • Concurrency Validation    │
    │ • Geolocator & Haversine    │                                      └──────────────┬──────────────┘
    │ • Google Maps HtmlView & QR │                                                     │ SQL Queries (pg)
    │ • Nominatim Auto-Geocoding  │                                                     ▼
    └─────────────────────────────┘                                      ┌─────────────────────────────┐
                                                                         │    PostgreSQL Database      │
                                                                         │                             │
                                                                         │ • users, venues, bookings   │
                                                                         │ • communities & messages    │
                                                                         │ • challenges & chat rooms   │
                                                                         └─────────────────────────────┘

| Komponen | Teknologi / Pustaka | Kegunaan |
| :--- | :--- | :--- |
| **Frontend Framework** | Flutter 3.x (Dart) | Antarmuka lintas platform (Android & Web) |
| **State Management** | `flutter_riverpod` | Pengelolaan *state* reaktif (Auth, GPS, Venues, Bookings, Admin) |
| **HTTP Client** | `dio` | Komunikasi REST API, penyisipan header `Authorization: Bearer <token>`, & geocoding |
| **Geolocation & Maps** | `geolocator`, `HtmlElementView`, Nominatim | Pembacaan GPS, formula *Haversine*, Google Maps Embed, & auto-fill alamat |
| **QR Ticket** | `qr_flutter` | Pembuatan kode QR unik pada E-Ticket |
| **Backend Runtime** | Node.js & Express.js | RESTful API server & routing |
| **Security** | `jsonwebtoken`, `bcryptjs`, `cors` | Autentikasi berbasis token, *hashing* password, & keamanan lintas domain |
| **Database** | PostgreSQL (`pg` driver) | Penyimpanan data relasional, `TEXT[]` untuk slot, & `JSONB` untuk perlengkapan |

---

## 📂 Struktur Proyek

    aplikasi-Sporthub/
    ├── backend/
    │   ├── package.json
    │   ├── .env                          # Konfigurasi environment (tidak di-commit)
    │   └── src/
    │       ├── server.js                 # Entry point server Express & global error handler
    │       ├── config/
    │       │   ├── db.js                 # Connection pool PostgreSQL
    │       │   └── jwt.js                # Validasi & pembacaan JWT_SECRET dari env
    │       ├── middleware/
    │       │   ├── authMiddleware.js     # Verifikasi JWT & Role-Based Access Control
    │       │   └── rateLimitMiddleware.js# Rate limiter endpoint autentikasi
    │       ├── controllers/
    │       │   ├── authController.js     # Register, Login, Get Me, Update Preferensi
    │       │   ├── venueController.js    # Venues, Bookings, Check-In, Cancel, & Admin Analytics
    │       │   └── socialController.js   # Communities, Challenges 1v1 & Mabar, Chat Rooms
    │       └── routes/
    │           └── apiRoutes.js          # Definisi seluruh endpoint /api/v1/*
    │
    └── frontend/
        └── sporthub/
            ├── pubspec.yaml
            └── lib/
                ├── main.dart             # Root app & switch autentikasi (Pemain vs Admin)
                ├── core/
                │   ├── constants/        # Palet warna & tipografi
                │   ├── network/          # Konfigurasi Dio & base URL (Web vs Android Emulator)
                │   ├── providers/        # Seluruh Riverpod Notifier & Provider
                │   ├── router/           # Navigasi utama aplikasi
                │   ├── services/         # LocationService (GPS & Haversine)
                │   └── utils/            # Animasi transisi/UI & formatter mata uang Rupiah
                └── features/
                    ├── admin/            # VenueAdminDashboard (KPI, Charts, Check-In, Auto-Location Venue)
                    ├── auth/             # Halaman Login, Register & Onboarding
                    ├── booking/          # Daftar Venue, Detail Venue, Maps, Date Picker, & E-Ticket QR
                    ├── community/        # Radar Komunitas & Chat Grup Komunitas
                    ├── challenge/        # Papan Tantangan, Buat Tantangan, & Chat Privat Lawan
                    └── profile/          # Profil Pemain, Edit Preferensi, & Riwayat E-Tiket

---

## 🗄️ Skema Database & Seed Data PostgreSQL

### A. DDL (Pembuatan Seluruh Tabel)
Jalankan skrip SQL berikut pada database `sporthub` di **pgAdmin 4** atau terminal `psql`:

    -- 1. Tabel Pengguna (Pemain & Admin Pengelola Venue)
    CREATE TABLE IF NOT EXISTS users (
      id VARCHAR(100) PRIMARY KEY,
      fullname VARCHAR(120) NOT NULL,
      email VARCHAR(150) UNIQUE,
      phone VARCHAR(30),
      password_hash TEXT,
      role VARCHAR(30) DEFAULT 'player',
      favorite_sports TEXT[] DEFAULT ARRAY['Futsal', 'Badminton'],
      skill_level VARCHAR(50) DEFAULT 'Menengah',
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    );

    -- 2. Tabel Lapangan / Venue
    CREATE TABLE IF NOT EXISTS venues (
      id VARCHAR(50) PRIMARY KEY,
      owner_id VARCHAR(100),
      name VARCHAR(150) NOT NULL,
      sport VARCHAR(50) NOT NULL,
      city VARCHAR(100) NOT NULL,
      address TEXT,
      hours VARCHAR(100) DEFAULT '08:00 - 23:00 WIB',
      rating VARCHAR(10) DEFAULT '4.8',
      price INT NOT NULL DEFAULT 100000,
      lat DOUBLE PRECISION NOT NULL,
      lng DOUBLE PRECISION NOT NULL,
      court_name VARCHAR(150) DEFAULT 'Lapangan Utama',
      booked_slots TEXT[] DEFAULT ARRAY[]::text[],
      equipments JSONB DEFAULT '[]'::jsonb,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    );

    -- 3. Tabel Pemesanan & E-Tiket
    CREATE TABLE IF NOT EXISTS bookings (
      id VARCHAR(50) PRIMARY KEY,
      user_id VARCHAR(100),
      venue_id VARCHAR(50),
      booking_code VARCHAR(50) NOT NULL,
      venue_name VARCHAR(150) NOT NULL,
      court_name VARCHAR(150) NOT NULL,
      date_text VARCHAR(100) NOT NULL,
      time_slot VARCHAR(150) NOT NULL,
      equipments JSONB DEFAULT '[]'::jsonb,
      rented_equipments TEXT[] DEFAULT ARRAY[]::text[],
      total_paid INT NOT NULL DEFAULT 0,
      status VARCHAR(30) DEFAULT 'booked',
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    );

    -- 4. Tabel Komunitas Radar (Radius 3 km)
    CREATE TABLE IF NOT EXISTS communities (
      id VARCHAR(50) PRIMARY KEY,
      name VARCHAR(150) NOT NULL,
      sport VARCHAR(50) NOT NULL,
      schedule VARCHAR(120) NOT NULL,
      members INT DEFAULT 1,
      lat DOUBLE PRECISION NOT NULL,
      lng DOUBLE PRECISION NOT NULL,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    );

    -- 5. Tabel Anggota & Chat Komunitas
    CREATE TABLE IF NOT EXISTS community_members (
      community_id VARCHAR(50) NOT NULL,
      user_id VARCHAR(100) NOT NULL,
      joined_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      PRIMARY KEY (community_id, user_id)
    );

    CREATE TABLE IF NOT EXISTS community_messages (
      id VARCHAR(50) PRIMARY KEY,
      community_id VARCHAR(50) NOT NULL,
      user_id VARCHAR(100),
      sender_name VARCHAR(100) NOT NULL,
      message TEXT NOT NULL,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    );

    -- 6. Tabel Papan Tantangan (Sparring 1v1 & Mabar Multi-Pemain)
    CREATE TABLE IF NOT EXISTS challenges (
      id VARCHAR(50) PRIMARY KEY,
      user_id VARCHAR(100),
      is_opponent BOOLEAN DEFAULT TRUE,
      schedule VARCHAR(120) NOT NULL,
      title VARCHAR(150) NOT NULL,
      sport VARCHAR(50) NOT NULL,
      venue VARCHAR(150) NOT NULL,
      level VARCHAR(50) DEFAULT 'Menengah',
      note TEXT,
      status VARCHAR(30) DEFAULT 'open',
      accepted_by VARCHAR(120),
      accepted_by_id VARCHAR(100),
      max_players INT DEFAULT 2,
      participants JSONB DEFAULT '[]'::jsonb,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    );

    -- 7. Tabel Ruang Chat Privat Sparring & Grup Mabar
    CREATE TABLE IF NOT EXISTS challenge_messages (
      id VARCHAR(50) PRIMARY KEY,
      challenge_id VARCHAR(50) NOT NULL,
      user_id VARCHAR(100),
      sender_name VARCHAR(100) NOT NULL,
      message TEXT NOT NULL,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    );

### B. Sample Seed Data (Venue & Komunitas)

    INSERT INTO venues (id, name, sport, city, address, hours, rating, price, lat, lng, court_name, booked_slots, equipments)
    VALUES
    (
      'ven-sby-01',
      'Arena Sport Center',
      'Futsal',
      'Surabaya',
      'Jl. Ahmad Yani No. 88, Gayungan, Surabaya',
      '08:00 - 23:00 WIB',
      '4.9',
      120000,
      -7.3298,
      112.7312,
      'Lapangan A · Vinyl Standar FIFA',
      ARRAY['19:00'],
      '[{"name": "Bola Futsal Match", "price": 15000, "stock": 5, "qty": 0}, {"name": "Rompi Tim (1 Set)", "price": 10000, "stock": 4, "qty": 0}]'::jsonb
    ),
    (
      'ven-bgr-01',
      'Pajajaran Sport Arena',
      'Futsal',
      'Bogor',
      'Jl. Raya Pajajaran No. 45, Bogor Tengah',
      '08:00 - 23:00 WIB',
      '4.9',
      140000,
      -6.5971,
      106.8060,
      'Lapangan A · Rumput Sintetis',
      ARRAY['19:00'],
      '[{"name": "Bola Futsal Match", "price": 15000, "stock": 5, "qty": 0}, {"name": "Rompi Tim (1 Set)", "price": 10000, "stock": 4, "qty": 0}]'::jsonb
    ),
    (
      'ven-bgr-02',
      'GOR Yasmin Badminton Hall',
      'Badminton',
      'Bogor',
      'Jl. KH. R. Abdullah Bin Nuh, Taman Yasmin, Bogor',
      '07:00 - 22:00 WIB',
      '4.8',
      75000,
      -6.5612,
      106.7745,
      'Court 1 · Karpet Vinyl BWF',
      ARRAY['20:00'],
      '[{"name": "Shuttlecock (1 Slop)", "price": 85000, "stock": 10, "qty": 0}, {"name": "Sewa Raket", "price": 20000, "stock": 6, "qty": 0}]'::jsonb
    )
    ON CONFLICT (id) DO NOTHING;

    INSERT INTO communities (id, name, sport, schedule, members, lat, lng)
    VALUES
    ('com-sby-01', 'Surabaya Selatan Futsal Club', 'Futsal', 'Kamis & Sabtu · 20:00 WIB', 22, -7.3305, 112.7320),
    ('com-bgr-01', 'Futsal Malam Pajajaran', 'Futsal', 'Rabu & Jumat · 20:00 WIB', 18, -6.5975, 106.8065)
    ON CONFLICT (id) DO NOTHING;

---

## 🚀 Instalasi & Menjalankan Aplikasi

### Prasyarat Lingkungan
- **Node.js** versi 18 atau lebih baru
- **PostgreSQL** versi 14 atau lebih baru
- **Flutter SDK** versi 3.x atau lebih baru
- **Google Chrome** (untuk target Web) atau **Android Emulator / Perangkat Fisik**

### Langkah 1: Clone Repositori
    git clone [https://github.com/affanmmz/aplikasi-Sporthub.git](https://github.com/affanmmz/aplikasi-Sporthub.git)
    cd aplikasi-Sporthub

### Langkah 2: Konfigurasi & Jalankan Backend
    cd backend
    npm install

Buat file `.env` di dalam folder `backend/`:

    PORT=5000
    DB_HOST=localhost
    DB_PORT=5432
    DB_USER=postgres
    DB_PASSWORD=password_postgres_anda
    DB_NAME=sporthub
    JWT_SECRET=sporthub_jwt_secret_key_2026

Jalankan server API:

    npm run dev

Server akan berjalan pada `http://localhost:5000` (uji kesehatan server melalui `GET http://localhost:5000/api/v1/health`).

### Langkah 3: Jalankan Frontend Flutter
Buka terminal baru pada root proyek:

    cd frontend/sporthub
    flutter pub get

- **Menjalankan pada Browser Web (Chrome):**
  `flutter run -d chrome`
- **Menjalankan pada Android Emulator:**
  `flutter run`
  > *Catatan:* `ApiClient` secara otomatis mengarahkan URL API ke `http://localhost:5000/api/v1` saat dijalankan di Web dan `[http://10.0.2.2:5000/api/v1](http://10.0.2.2:5000/api/v1)` saat dijalankan di Android Emulator.

---

## 📡 Dokumentasi REST API Lengkap

Base URL: `http://localhost:5000/api/v1`

### 1. Autentikasi (`/auth`)
| Method | Endpoint | Deskripsi | Body / Query |
| :--- | :--- | :--- | :--- |
| `POST` | `/auth/register` | Mendaftarkan akun pemain / pengelola baru | `{ "fullname", "email", "password", "role", "favoriteSports", "skillLevel" }` |
| `POST` | `/auth/login` | Masuk & mendapatkan token JWT | `{ "email", "password" }` |
| `GET` | `/auth/me` | Mengambil profil dari token aktif | Header: `Authorization: Bearer <token>` |
| `PUT` | `/auth/preferences` | Memperbarui olahraga favorit & level | `{ "userId", "favoriteSports", "skillLevel" }` |

### 2. Venue & Pemesanan (`/venues` & `/bookings`)
| Method | Endpoint | Deskripsi | Body / Query |
| :--- | :--- | :--- | :--- |
| `GET` | `/venues` | Mengambil seluruh daftar lapangan | - |
| `GET` | `/bookings` | Mengambil tiket user / cek slot terisi per venue & tanggal | Query: `?userId=...` atau `?venueName=...&dateText=...` |
| `POST` | `/bookings` | Membuat pemesanan baru (`409` jika bentrok) | `{ "userId", "venueId", "venueName", "courtName", "dateText", "timeSlot", "equipments", "totalPaid" }` |
| `PATCH` | `/bookings/:id/checkin` | Mengubah status tiket menjadi `checked_in` | `{ "userId" }` |
| `PATCH` | `/bookings/:id/cancel` | Membatalkan tiket & membuka slot jam | `{ "userId" }` |

### 3. Dashboard Admin Pengelola Venue (`/admin`)
| Method | Endpoint | Deskripsi | Body / Query |
| :--- | :--- | :--- | :--- |
| `GET` | `/admin/bookings` | Mengambil venue milik pengelola, transaksi, KPI, & grafik pendapatan | Query: `?ownerId=...&period=Today\|Weekly\|Monthly` |
| `POST` | `/admin/venues` | Menambahkan lapangan baru beserta koordinat & alamat otomatis | `{ "ownerId", "name", "sport", "city", "address", "price", "lat", "lng" }` |
| `POST` | `/admin/checkin-code` | Memverifikasi kode tiket pemain (`SH-XXXX`) di lokasi venue | `{ "bookingCode" }` |

### 4. Komunitas Radar (`/communities`)
| Method | Endpoint | Deskripsi | Body / Query |
| :--- | :--- | :--- | :--- |
| `GET` | `/communities` | Mengambil semua komunitas olahraga | - |
| `POST` | `/communities` | Membuat komunitas baru di titik GPS | `{ "name", "sport", "schedule", "lat", "lng" }` |
| `POST` | `/communities/:id/join` | Bergabung ke dalam grup komunitas | `{ "userId", "userName" }` |
| `GET` | `/communities/:id/messages` | Mengambil riwayat obrolan komunitas | - |
| `POST` | `/communities/:id/messages` | Mengirim pesan ke grup komunitas | `{ "userId", "senderName", "message" }` |

### 5. Papan Tantangan & Chat Privat (`/challenges`)
| Method | Endpoint | Deskripsi | Body / Query |
| :--- | :--- | :--- | :--- |
| `GET` | `/challenges` | Mengambil daftar tantangan sparring & mabar | - |
| `POST` | `/challenges` | Membuat postingan Cari Lawan / Cari Rekan | `{ "userId", "creatorName", "isOpponent", "maxPlayers", "schedule", "title", "sport", "venue", "level", "note" }` |
| `PATCH` | `/challenges/:id/accept` | Menerima tantangan 1v1 / gabung mabar | `{ "challengerId", "challengerName" }` |
| `DELETE` | `/challenges/:id` | Membatalkan postingan oleh pembuat | `{ "userId" }` |
| `GET` | `/challenges/:id/messages` | Membaca pesan chat (`403` jika bukan peserta) | Query: `?userId=...` |
| `POST` | `/challenges/:id/messages` | Mengirim pesan chat (`403` jika bukan peserta) | `{ "userId", "senderName", "message" }` |

---

## 🧪 Skenario Pengujian Konkurensi & Keamanan

Untuk menguji integritas transaksi multi-pengguna secara langsung:
1. Buka aplikasi pada **2 jendela browser berbeda** (Jendela Normal & Jendela Incognito) lalu masuk dengan 2 akun berbeda (**Akun A** dan **Akun B**).
2. **Uji Anti-Double Booking:**
   - Pilih venue, tanggal, dan jam yang sama pada Akun A dan Akun B.
   - Klik **Lanjut Bayar** pada Akun A (berhasil terbit E-Ticket QR), lalu klik **Lanjut Bayar** pada Akun B → sistem menolak dengan pesan bentrok jadwal (`409 Conflict`).
3. **Uji Eksklusivitas Sparring & Privasi Chat:**
   - Akun A membuat postingan **Cari Lawan**.
   - Akun B menekan **Terima Tantangan** → status berubah menjadi **SUDAH ADA LAWANNYA** dan tombol **Chat Lawan** muncul hanya di layar Akun A dan Akun B.
   - Jika login menggunakan **Akun C**, tombol chat tidak ditampilkan dan akses langsung ke endpoint pesan diblokir oleh backend (`403 Forbidden`).
4. **Uji Alur Admin Venue & Check-In:**
   - Login sebagai **Pengelola Venue**, tambah lapangan baru menggunakan fitur pencarian lokasi otomatis (Nominatim + Google Maps), lalu lakukan pemesanan lapangan tersebut dari akun Pemain.
   - Masukkan kode tiket `SH-XXXX` pada kolom **Verifikasi Check-In E-Ticket** di Dashboard Admin → status tiket berubah menjadi `Checked In` dan metrik KPI serta grafik pendapatan diperbarui otomatis.

---

## 🔧 Troubleshooting Umum

| Masalah | Penyebab | Solusi |
| :--- | :--- | :--- |
| `column "booked_slots" is of type text[] but expression is of type jsonb` | Format array PostgreSQL salah saat `INSERT` venue baru atau query manual | Gunakan sintaks `'{}'::text[]` atau `ARRAY[]::text[]` alih-alih `'[]'::jsonb` pada kolom `booked_slots` |
| `Connection refused` pada Android Emulator | Android Emulator tidak mengenali `localhost` komputer host | Pastikan `ApiClient` menggunakan `10.0.2.2:5000` untuk target Android |
| Lokasi GPS menampilkan default / gagal mendeteksi | Izin lokasi pada browser atau emulator belum diizinkan | Klik ikon gembok di address bar browser → **Allow Location**, lalu ketuk nama kota di Beranda untuk *refresh* |
| Data E-Tiket kosong setelah login | Akun baru belum memiliki riwayat transaksi di tabel `bookings` | Lakukan pemesanan lapangan baru; E-Tiket otomatis terikat pada `user_id` akun yang sedang aktif |

---

## 👨‍💻 Identitas Pengembang

- **Nama:** Muhamad Affan Malakaini
- **NIM:** 24051214177
- **Repositori:** [https://github.com/affanmmz/aplikasi-Sporthub](https://github.com/affanmmz/aplikasi-Sporthub)

---

## 📄 Lisensi
Proyek ini dikembangkan oleh **Muhamad Affan Malakaini (24051214177)** untuk keperluan akademik dan pengembangan portofolio perangkat lunak *multi-platform*.


