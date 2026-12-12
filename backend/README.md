# SportHub — Backend (REST API)

REST API untuk aplikasi **SportHub**: pemesanan lapangan olahraga, E-Ticket, radar komunitas, papan tantangan (sparring dan mabar), dan dashboard pengelola venue. Dibangun dengan **Node.js + Express** dan **PostgreSQL**, dengan autentikasi **JWT**.

> Aplikasi klien (Flutter) ada di folder [`../frontend/sporthub`](../frontend/sporthub).

## Teknologi

| Komponen | Teknologi |
|---|---|
| Runtime / framework | Node.js (ES Modules), Express 5 |
| Basis data | PostgreSQL (driver `pg`) |
| Autentikasi | JSON Web Token (`jsonwebtoken`), hashing kata sandi `bcryptjs` |
| Lainnya | `cors`, `dotenv`, `nanoid`, `nodemon` (dev) |

## Prasyarat

- Node.js 18 atau lebih baru
- PostgreSQL 14 atau lebih baru
- npm

## Struktur Folder

```
backend/
├── package.json
└── src/
    ├── server.js                  # entry point Express (port default 5000)
    ├── config/db.js               # koneksi PostgreSQL (pg Pool)
    ├── routes/apiRoutes.js        # seluruh rute, prefiks /api/v1
    └── controllers/
        ├── authController.js      # registrasi, login, profil, preferensi
        ├── venueController.js     # venue, pemesanan, E-Ticket, admin venue
        └── socialController.js    # komunitas, tantangan, obrolan
```

## Menjalankan

1. **Pasang dependensi**

   ```bash
   cd backend
   npm install
   ```

2. **Buat database** (nama bebas, contoh `sporthub`)

   ```bash
   psql -U postgres -c "CREATE DATABASE sporthub;"
   ```

3. **Buat tabel**: jalankan skema pada bagian [Skema Database](#skema-database) ke database tersebut.

4. **Buat file `.env`** di folder `backend/` (lihat [Variabel Lingkungan](#variabel-lingkungan)).

5. **Jalankan server**

   ```bash
   npm run dev     # dengan nodemon (auto-reload)
   npm start       # tanpa auto-reload
   ```

6. **Cek server**: buka `http://localhost:5000/api/v1/health`. Respons yang benar:

   ```json
   { "status": "OK", "message": "SportHub API is running" }
   ```

## Variabel Lingkungan

Buat `backend/.env`. File ini sudah masuk `.gitignore`, jangan di-commit.

```env
PORT=5000
PGHOST=localhost
PGPORT=5432
PGUSER=postgres
PGPASSWORD=password_postgres_anda
PGDATABASE=sporthub
JWT_SECRET=ganti_dengan_string_acak_yang_panjang
```

| Variabel | Default | Keterangan |
|---|---|---|
| `PORT` | `5000` | Port server API |
| `PGHOST` | `localhost` | Host PostgreSQL |
| `PGPORT` | `5432` | Port PostgreSQL |
| `PGUSER` | `postgres` | User PostgreSQL |
| `PGPASSWORD` | — | Kata sandi PostgreSQL (wajib diisi) |
| `PGDATABASE` | `sporthub` | Nama database |
| `JWT_SECRET` | `sporthub_secret_key` | Kunci penandatangan JWT. **Wajib diganti** di luar development |

> **Perhatian:** kode membaca variabel berawalan `PG` (`PGHOST`, `PGUSER`, dst.). Nama seperti `DB_HOST`, `DB_USER`, `DB_PASSWORD`, atau `DB_NAME` **tidak dibaca** oleh `src/config/db.js`.

## Skema Database

Backend memakai 8 tabel: `users`, `venues`, `bookings`, `communities`, `community_members`, `community_messages`, `challenges`, `challenge_messages`.

<details>
<summary><b>Klik untuk melihat skema SQL lengkap</b></summary>

```sql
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
```

</details>

Data contoh venue dan komunitas (seed) opsional; tanpa seed, daftar lapangan dan komunitas akan kosong sampai pengelola menambahkannya melalui aplikasi.

## Autentikasi dan Peran

- Peran: `player` (pemain) dan `venue_admin` (pengelola venue). Peran dipilih saat registrasi lewat field `role`; nilai selain `venue_admin` dianggap `player`.
- Login memakai **email dan kata sandi**. Kata sandi disimpan sebagai hash bcrypt.
- JWT berlaku **7 hari** dan memuat `id`, `email`, `role`. Kirim pada header `Authorization: Bearer <token>`.
- Saat ini hanya `GET /auth/me` yang memverifikasi token. Endpoint lain menerima identitas pengguna dari body atau query (mis. `userId`). Lihat [Keterbatasan](#keterbatasan-yang-diketahui).

## Endpoint

Base URL: `http://localhost:5000/api/v1`

| Metode | Endpoint | Fungsi |
|---|---|---|
| GET | `/health` | Cek status server |
| POST | `/auth/register` | Registrasi (`fullname`, `email`, `phone`, `password`, `favoriteSports`, `skillLevel`, `role`) |
| POST | `/auth/login` | Login (`email`, `password`) |
| GET | `/auth/me` | Profil dari token JWT |
| PUT | `/auth/preferences` | Ubah olahraga favorit dan level (`userId`, `favoriteSports`, `skillLevel`) |
| GET | `/venues` | Daftar lapangan |
| GET | `/bookings` | Daftar pemesanan (query: `userId`, `venueName`, `dateText`) |
| POST | `/bookings` | Buat pemesanan dan E-Ticket `SH-XXXX` |
| PATCH | `/bookings/:id/checkin` | Check-in (hanya dari status `booked`) |
| PATCH | `/bookings/:id/cancel` | Batalkan pemesanan |
| POST | `/admin/venues` | Tambah lapangan (`ownerId`, `name`, `sport`, `city`, `address`, `price`, `lat`, `lng`, ...) |
| GET | `/admin/bookings` | Analitik pemesanan pengelola (query: `ownerId`, `period`: `Today` / `Weekly` / `Monthly`) |
| POST | `/admin/checkin-code` | Verifikasi tiket dengan kode (`bookingCode`) |
| GET | `/communities` | Daftar komunitas |
| POST | `/communities` | Buat komunitas (`name`, `sport`, `schedule`, `lat`, `lng`) |
| POST | `/communities/:id/join` | Gabung komunitas (`userId`, `userName`) |
| GET | `/communities/:id/messages` | Pesan komunitas |
| POST | `/communities/:id/messages` | Kirim pesan (`userId`, `senderName`, `message`) |
| GET | `/challenges` | Daftar tantangan |
| POST | `/challenges` | Buat tantangan sparring atau mabar |
| PATCH | `/challenges/:id/accept` | Terima tantangan atau bergabung mabar (`challengerId`, `challengerName`) |
| DELETE | `/challenges/:id` | Hapus tantangan (hanya pembuat; body `userId`) |
| GET | `/challenges/:id/messages` | Pesan obrolan (query `userId`, hanya peserta) |
| POST | `/challenges/:id/messages` | Kirim pesan obrolan (`userId`, `senderName`, `message`) |

### Contoh Penggunaan

```bash
# Registrasi pemain
curl -X POST http://localhost:5000/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{"fullname":"Budi","email":"budi@mail.com","password":"rahasia123","role":"player"}'

# Login
curl -X POST http://localhost:5000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"budi@mail.com","password":"rahasia123"}'

# Profil (pakai token dari login)
curl http://localhost:5000/api/v1/auth/me -H "Authorization: Bearer <token>"

# Buat pemesanan
curl -X POST http://localhost:5000/api/v1/bookings \
  -H "Content-Type: application/json" \
  -d '{"venueName":"Arena Sport Center","dateText":"Sab 12 Des","timeSlot":"19:00 - 21:00","totalPaid":250000}'
```

## Aturan Bisnis Utama

- **Pemesanan:** `venueName`, `dateText`, dan `timeSlot` wajib diisi (`400`). Jika sudah ada pemesanan bukan-`cancelled` pada venue, tanggal, dan jam yang sama, server membalas `409`. Kode tiket berformat `SH-` diikuti 4 digit acak.
- **Status tiket:** `booked` → `checked_in` atau `cancelled`. Perubahan dari status lain ditolak (`400`).
- **Sparring (1 lawan 1):** hanya penerima pertama yang berhasil; penerima berikutnya mendapat `409`. Pembuat tidak bisa menerima tantangannya sendiri.
- **Mabar:** peserta ditambahkan hingga `max_players`; bergabung ganda atau melebihi kuota ditolak (`409`).
- **Obrolan tantangan:** membaca atau mengirim pesan oleh non-peserta ditolak (`403`).

## Keterbatasan yang Diketahui

- Pemeriksaan bentrok jadwal memakai query sebelum `INSERT` tanpa transaksi atau unique constraint pada (venue, tanggal, jam), sehingga dua permintaan yang tiba bersamaan secara teori masih dapat lolos keduanya.
- Sebagian besar endpoint belum memverifikasi JWT (identitas diambil dari body/query).
- Kode tiket hanya 4 digit acak; jika bertabrakan dan kolom dibuat unik, penyimpanan dapat gagal.
- Pembayaran belum terintegrasi (simulasi di sisi klien).
- Belum ada pengujian otomatis pada backend.

## Lisensi

ISC (sesuai `package.json`).
