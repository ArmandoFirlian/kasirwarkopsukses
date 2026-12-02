# Kasir Warkop Sukses — Point of Sale (POS) & System Order Warkop

Sistem aplikasi Point of Sale (POS) dan pemesanan pelanggan berbasis web dan mobile yang dirancang khusus untuk operasional warung kopi (warkop). Aplikasi ini mengintegrasikan backend RESTful API berbasis Laravel dengan frontend multiplatform Flutter, dilengkapi arsitektur hybrid deployment yang mendukung lingkungan serverless Vercel serta kontainerisasi Docker.

---

## 1. Ikhtisar Sistem & Arsitektur

Kasir Warkop Sukses menghubungkan operasional meja pelanggan, kasir, dan pemilik warkop dalam satu ekosistem terpadu. Sistem ini menerapkan pemisahan tanggung jawab melalui arsitektur terstruktur:

- **Backend Architecture**: Menggunakan gaya monolitik terstruktur berbasis MVC (Model-View-Controller) Laravel. Logika bisnis dipisah dalam lapisan Controller dan Model Eloquent, diproteksi otentikasi Sanctum serta otorisasi berbasis peran (RBAC).
- **Client Architecture**: Menggunakan pendekatan 4-Layer Architecture pada Flutter (`UI Widget`, `State Controller / ChangeNotifier`, `Repository`, dan `ApiClient / Local Store`). Layar antarmuka mendukung state adaptif 4 kondisi (*Loading*, *Success*, *Empty*, *Failure*) dan mekanisme sinkronisasi antrean *offline* berbasis kunci idempotensi (`client_ref`).
- **Deployment Adapter**: Dilengkapi adapter khusus `api/index.php` dan `vercel.json` untuk pengoperasian *serverless* di Vercel (`kasirwarkopsukses.vercel.app`), serta berkas `Dockerfile` dan `Caddyfile` untuk penyebaran mandiri di server VPS.

---

## 2. Struktur Repositori

Struktur direktori utama repositori dikelompokkan berdasarkan komponen sistem sebagai berikut:

```text
kasirwarkopsukses/
├── .github/
│   └── workflows/          # Pipeline CI/CD pengujian dan otomasi
├── api/                    # Serverless gateway adapter untuk Vercel (api/index.php)
├── backend/                # Source code Backend Laravel (REST API, Migrations, Models, Controllers)
├── docs/                   # Dokumentasi teknis, kontrak API, dan spesifikasi SRS
├── frontend/               # Source code Client Flutter (UI Widgets, Repositories, State Management)
├── Caddyfile               # Konfigurasi reverse proxy & HTTPS web server Caddy
├── Dockerfile              # Konfigurasi kontainerisasi aplikasi
└── vercel.json             # Konfigurasi deployment serverless Vercel
```

---

## 3. Fitur-Fitur Utama

Sistem menyediakan fungsi operasional komprehensif bagi tiga grup pengguna:

### A. Pelanggan (Mode Publik Tanpa Login)
- **Katalog Menu Digital**: Mengakses daftar menu makanan dan minuman aktif tanpa memerlukan pembuatan akun (`GET /api/v1/public/menu`).
- **Pemesanan Mandiri**: Mengirim pesanan langsung (`POST /api/v1/public/orders`) dengan menentukan nama/nomor meja, jumlah pesanan, dan metode pembayaran (*cash* atau *QRIS*).
- **Pelacakan Kode Pesanan**: Mendapatkan kode unik pesanan (misalnya `WS-ABC123`) untuk melacak status penyiapan menu (`GET /api/v1/public/orders/{code}`).

### B. Kasir / Operator POS
- **Otentikasi & Keamanan Sesi**: Login berbasis token Sanctum (`POST /api/v1/auth/login`) dengan hak akses spesifik kasir.
- **Antarmuka POS Real-Time**: Pencarian menu instan, pembuatan pesanan kasir (`POST /api/v1/transactions`), perhitungan kembalian otomatis, serta pencetakan struk transaksi.
- **Penerimaan & Penyelesaian Pesanan**: Memproses dan memperbarui status pesanan masuk dari pelanggan web (`PATCH /api/v1/orders/{id}/status` dengan status `accepted`, `completed`, atau `cancelled`).
- **Mode Offline Adaptif**: Menyimpan transaksi lokal saat koneksi terputus dan mengunduh ulang antrean transaksi secara idempoten saat terhubung kembali.

### C. Administrator / Pemilik Warkop
- **Manajemen Katalog & Inventaris**: Membuat (`POST /api/v1/products`), mengubah harga (`PUT /api/v1/products/{id}`), mengelola stok produk, serta menonaktifkan menu (`DELETE /api/v1/products/{id}`).
- **Peringatan Stok Menipis**: Memantau item menu yang membutuhkan pengisian ulang stok melalui `/api/v1/products/low-stock`.
- **Rekap Laporan Keuangan**: Mengakses laporan omset pendapatan harian (`GET /api/v1/reports/daily`) dan bulanan (`GET /api/v1/reports/monthly`) beserta daftar produk terlaris.

---

## 4. Persyaratan Sistem & Dependensi

Untuk menjalankan repositori ini secara lokal, pastikan perangkat Anda telah terpasang perangkat lunak berikut:

- **PHP**: versi 8.1 atau lebih baru (dengan ekstensi `pdo`, `mbstring`, `openssl`, `tokenizer`, `xml`).
- **Composer**: Dependency manager PHP.
- **Database**: MySQL 8.0+, PostgreSQL, atau SQLite.
- **Node.js & npm**: versi 18+ (opsional untuk *build assets* Vite).
- **Flutter SDK**: versi 3.x+ (untuk menjalankan aplikasi klien Android/iOS/Desktop).
- **Git**: Untuk manajemen kode sumber.

---

## 5. Panduan Menjalankan Sistem di Lingkungan Lokal

### A. Persiapan & Menjalankan Backend Laravel

1. Masuk ke direktori `backend`:
   ```bash
   cd backend
   ```

2. Salin berkas konfigurasi lingkungan dan pasang dependensi Composer:
   ```bash
   cp .env.example .env
   composer install
   ```

3. Generate kunci aplikasi dan jalankan migrasi basis data beserta seeder data awal:
   ```bash
   php artisan key:generate
   php artisan migrate --seed
   ```
   *Catatan: Migration seeder akan otomatis mengisi data menu awal dan akun pengujian.*

4. Jalankan server lokal Laravel:
   ```bash
   php artisan serve --host=127.0.0.1 --port=8000
   ```
   Backend REST API kini aktif dan siap melayani permintaan di `http://127.0.0.1:8000/api/v1`.

### B. Akun Pengujian Default (Seeder Data)

- **Akun Admin**: Email `admin@warkop.test` (Hak Akses Penuh: POS, Inventaris Produk, Stok, Laporan Keuangan, Manajemen User).
- **Akun Kasir**: Email `kasir@warkop.test` (Hak Akses Operasional: POS & Penyelesaian Pesanan).

### C. Persiapan & Menjalankan Klien Flutter

1. Buka terminal baru dan masuk ke direktori `frontend`:
   ```bash
   cd frontend
   ```

2. Unduh seluruh dependensi Flutter:
   ```bash
   flutter pub get
   ```

3. Konfigurasi alamat Base URL API sesuai target perangkat uji:
   - **Android Emulator**: Gunakan `http://10.0.2.2:8000/api/v1` (alias ke localhost komputer).
   - **Browser (Chrome/Web)** / **Desktop**: Gunakan `http://127.0.0.1:8000/api/v1`.
   - **Perangkat Fisik HP (Wi-Fi)**: Jalankan `php artisan serve --host=0.0.0.0` dan sesuaikan URL ke IP Wi-Fi laptop.

4. Jalankan aplikasi Flutter:
   ```bash
   flutter run
   ```

---

## 6. Kontrak REST API & Ringkasan Endpoint

Backend Laravel menyediakan endpoint REST API v1 berformat respon JSON standar. Setiap permintaan terproteksi wajib menyertakan header `Accept: application/json` serta token autentikasi.

### Tabel Ringkasan Endpoint API Utama

| Category | Method | Endpoint Path | Auth Status | Expected Status | Deskripsi Singkat |
|---|---|---|---|---|---|
| **Public** | `GET` | `/api/v1/public/menu` | Public | `200 OK` | Mengambil daftar menu aktif untuk pelanggan. |
| **Public** | `POST` | `/api/v1/public/orders` | Public | `201 Created` | Membuat pesanan pelanggan baru (menghasilkan `order_code`). |
| **Public** | `GET` | `/api/v1/public/orders/{code}` | Public | `200 OK` | Memeriksa detail dan status pesanan pelanggan. |
| **Auth** | `POST` | `/api/v1/auth/login` | Public | `200 OK` | Login staf untuk memperoleh token otentikasi. |
| **Auth** | `GET` | `/api/v1/auth/me` | Bearer Token | `200 OK` | Memeriksa data profil pengguna yang sedang aktif. |
| **Auth** | `POST` | `/api/v1/auth/logout` | Bearer Token | `200 OK` | Mencabut token otentikasi aktif. |
| **POS** | `POST` | `/api/v1/transactions` | Bearer Token | `201 Created` | Memproses checkout pembayaran langsung di kasir. |
| **POS** | `GET` | `/api/v1/transactions` | Bearer Token | `200 OK` | Mengambil riwayat transaksi harian kasir. |
| **Orders** | `GET` | `/api/v1/orders` | Bearer Token | `200 OK` | Mengambil daftar pesanan pelanggan masuk (`source: web`). |
| **Orders** | `PATCH` | `/api/v1/orders/{id}/status` | Bearer Token | `200 OK` | Mengubah status pesanan (`accepted`, `completed`, `cancelled`). |
| **Products**| `GET` | `/api/v1/products` | Bearer Token | `200 OK` | Mengambil daftar seluruh produk dan stok. |
| **Products**| `GET` | `/api/v1/products/low-stock` | Bearer (Admin) | `200 OK` | Mengambil daftar produk dengan stok di bawah ambang batas. |
| **Products**| `POST` | `/api/v1/products` | Bearer (Admin) | `201 Created` | Menambahkan item menu baru ke dalam basis data. |
| **Products**| `PUT` | `/api/v1/products/{id}` | Bearer (Admin) | `200 OK` | Memperbarui data produk, harga, dan ketersediaan. |
| **Products**| `DELETE`| `/api/v1/products/{id}` | Bearer (Admin) | `200 OK` | Menonaktifkan produk menu. |
| **Reports** | `GET` | `/api/v1/reports/daily` | Bearer (Admin) | `200 OK` | Mengambil rekap omset dan penjualan harian warkop. |
| **Reports** | `GET` | `/api/v1/reports/monthly` | Bearer (Admin) | `200 OK` | Mengambil rekap omset dan penjualan bulanan warkop. |

---

## 7. Pengujian & Uji Manual

### A. Uji Manual dengan Postman / Bruno
Dokumentasi pengujian manual dan koleksi kontrak API lengkap tersedia di dalam berkas `docs/Panduan_Tes_Postman_dan_Kontrak_API_KasirWarkopSukses.docx`. Pengujian dapat dilakukan dengan mengimpor endpoint ke dalam aplikasi Postman atau Bruno dengan menyertakan header wajib `Accept: application/json`.

### B. Otomatisasi Pengujian Backend (Feature Test)
Untuk menjalankan pengujian fitur otomatis pada backend Laravel:
```bash
cd backend
php artisan test
```

---

## 8. Deployment

Aplikasi ini mendukung skenario deployment ganda:
- **Serverless Vercel**: Memanfaatkan konfigurasi `vercel.json` dan adapter `api/index.php` untuk menjalankan backend Laravel di atas infrastruktur *serverless* Vercel (`kasirwarkopsukses.vercel.app`).
- **Docker & Caddy**: Memanfaatkan `Dockerfile` dan `Caddyfile` untuk mengemas aplikasi dalam kontainer terisolasi yang dilengkapi manajemen sertifikat SSL otomatis.

---

## 9. Lisensi & Kontributor

Dikembangkan oleh **Armando Firlian** dan Tim Pengembang Kasir Warkop Sukses sebagai solusi sistem kasir terpadu berbasis cloud dan mobile. Lisensi repositori ini diatur di bawah ketentuan lisensi internal proyek.
