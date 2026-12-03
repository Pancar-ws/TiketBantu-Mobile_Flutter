# FEATURES.md — Daftar Fitur TiketBantu (Flutter)

## 📋 Overview

Dokumen ini berisi daftar lengkap fitur aplikasi **TiketBantu** (Sistem Helpdesk & Pengaduan Fasilitas Kampus) versi **Flutter (Offline-First / Standalone)**, dikelompokkan berdasarkan modul dan prioritas pengembangan.

> **📝 Catatan Sinkronisasi Flutter**
> Seluruh fitur tetap menggunakan arsitektur lokal tanpa backend:
> 1. Persistensi utama menggunakan **Drift (SQLite)** dan manajemen sesi menggunakan **SharedPreferences**.
> 2. Lampiran dibatasi maksimal **1 foto per tiket**, format JPG/PNG (`<= 5 MB`), disimpan di direktori internal aplikasi (`path_provider`).

### Legenda Prioritas
| Label | Arti |
|---|---|
| 🔴 P0 | Must Have — Fitur wajib, MVP |
| 🟡 P1 | Should Have — Penting, post-MVP |
| 🟢 P2 | Nice to Have — Enhancement, v2 |

### Legenda Role
| Kode | Role |
|---|---|
| A | Admin (Monitoring & Pengelolaan Sistem) |
| G | Agen / Petugas (Teknisi Penanganan Aduan) |
| U | User / Pelapor Umum (Mahasiswa, Dosen, Civitas) |

### Data Source (Flutter Local)
| Data | Sumber |
|---|---|
| User & Auth | Tabel Drift `users`; sesi disimpan di `SharedPreferences` (`SessionManager`) |
| Tiket & Stat | Tabel Drift `tickets`, `categories` |
| Dukungan | Tabel Drift `ticket_supports` |
| Komentar | Tabel Drift `comments` |
| Lampiran Foto | Direktori internal via `path_provider` (`ticket_photos/{ticketId}.jpg`) |

---

## 1. 🔐 Modul Autentikasi & Manajemen Sesi

| # | Fitur | Prioritas | Role | Deskripsi |
|---|---|---|---|---|
| 1.1 | Login Multi-Role | 🔴 P0 | A/G/U | Form login terpusat untuk Admin, Agen, dan Pelapor |
| 1.2 | Logout & Clear Session | 🔴 P0 | A/G/U | Logout aman dengan dialog konfirmasi, membersihkan data sesi di `SharedPreferences` |
| 1.3 | Session Guard (`GoRouter`) | 🔴 P0 | A/G/U | Redirect otomatis ke `/login` jika belum login dan membatasi akses rute sesuai role |
| 1.4 | User Context, Stats & Shortcuts | 🔴 P0 | A/G/U | Menampilkan identitas user, `UserStatsCard`, `QuickShortcutsCard`, serta `HelpAndInfoCard` di layar Profil |
| 1.5 | Register User Baru | 🔴 P0 | U | Pendaftaran akun pelapor umum (role default = `PELAPOR`) |

---

## 2. 📊 Modul Dashboard & Feed (Adaptif 1/2 Kolom)

| # | Fitur | Prioritas | Role | Deskripsi |
|---|---|---|---|---|
| 2.1 | Layout Adaptif (1/2 Kolom) | 🔴 P0 | A/G/U | Compact (`<600dp`): single-column; Expanded (`>=840dp`): 2 kolom (Feed Kiri + Search/Filter/Stats Kanan) |
| 2.2 | Dashboard User (Public Feed) | 🔴 P0 | U | Pelapor melihat seluruh aduan publik, mencari, filter, dan memberi dukungan |
| 2.3 | Dashboard Agen (Default Most Liked) | 🔴 P0 | G | Tampilan default Agen mengurutkan aduan publik berdasarkan dukungan terbanyak (*Most Liked*) |
| 2.4 | Dashboard Admin (Pure Monitoring) | 🔴 P0 | A | Halaman monitoring total aduan, status, dan statistik per kategori tanpa *assignment* manual |
| 2.5 | Infinite Scroll Feed | 🔴 P0 | A/G/U | Muat daftar aduan bertahap menggunakan `ListView.builder` + `ScrollController` & `RefreshIndicator` |
| 2.6 | Blok Aduan Selesai (`✓ Selesai`) | 🔴 P0 | A/G/U | Aduan berstatus `SELESAI` / `DITUTUP` otomatis dikelompokkan di bagian paling bawah feed dengan **Badge Centang Hijau** |
| 2.7 | Widget Ringkasan Statistik | 🟡 P1 | A/G/U | Menampilkan jumlah aduan baru, diproses, selesai, dan total pengguna terdampak |
| 2.8 | Quick Action Shortcuts | 🟡 P1 | A/G/U | Pintasan cepat pada Profil: *Aduan Saya*, *Aduan Saya Dukung*, dan *Buat Aduan Baru* |

---

## 3. 🎫 Modul Pengaduan & Tiket (Inti)

### 3.1 Manajemen Aduan & Penanganan Linear

| # | Fitur | Prioritas | Role | Deskripsi |
|---|---|---|---|---|
| 3.1.1 | Buat Aduan Baru | 🔴 P0 | U/A | Form pelaporan permasalahan fasilitas kampus (100% Aduan Publik) |
| 3.1.2 | Claim Tugas Langsung (Linear Queue) | 🔴 P0 | G | Agen dapat langsung mengklaim aduan berstatus `BARU` (disertai dialog konfirmasi) |
| 3.1.3 | Edit Aduan (Kondisi Status Baru) | 🔴 P0 | U/A | Pelapor dapat mengedit judul/deskripsi selama status aduan masih `BARU` |
| 3.1.4 | Pembaruan Status Penanganan | 🔴 P0 | G/A | Agen mengubah status aduan secara linier (`BARU` → `DIPROSES` → `SELESAI` / `DITUTUP`) |
| 3.1.5 | Detail View Aduan Mode Read-Only | 🔴 P0 | A/G/U | Halaman detail aduan lengkap beserta foto bukti dan riwayat penanganan |
| 3.1.6 | Hapus Aduan (Soft Delete) | 🔴 P0 | A | Admin dapat menghapus aduan yang tidak sesuai/duplikat (`deletedAt`) |
| 3.1.7 | Penguncian Aduan Selesai/Ditutup | 🔴 P0 | A/G/U | Tiket berstatus `SELESAI` / `DITUTUP` otomatis terkunci dari pengeditan lanjutan |

### 3.2 Metadata Aduan (100% Publik, Tanpa Prioritas)

| # | Fitur | Prioritas | Role | Deskripsi |
|---|---|---|---|---|
| 3.2.1 | Judul & Deskripsi Masalah | 🔴 P0 | U/A | Input judul dan rincian deskripsi kerusakan fasilitas |
| 3.2.2 | Kategori Permasalahan | 🔴 P0 | U/A | Pilihan kategori: Teknologi & IT, Fasilitas Ruangan, Infrastruktur Umum |
| 3.2.3 | Lokasi Spesifik | 🔴 P0 | U/A | Input lokasi kampus (Gedung, Lantai, Ruangan) |
| 3.2.4 | Aduan 100% Publik | 🔴 P0 | U/A | Seluruh aduan bersifat **Publik** dan dapat dilihat semua civitas akademika |
| 3.2.5 | Urgensi Berdasarkan *Most Liked* | 🔴 P0 | A/G/U | Skala prioritas manual dihapus; urgensi ditentukan otomatis dari akumulasi dukungan |

### 3.3 Dukungan Aduan ("Saya Juga Mengalami" / Most Liked)

| # | Fitur | Prioritas | Role | Deskripsi |
|---|---|---|---|---|
| 3.3.1 | Tombol "Saya Juga Mengalami" | 🔴 P0 | U/G/A | Toggle satu-klik untuk mendukung aduan publik yang sama |
| 3.3.2 | Counter Jumlah Pengguna Terdampak | 🔴 P0 | A/G/U | Menampilkan jumlah akumulasi dukungan secara reaktif via Drift `Stream` |
| 3.3.3 | Agregasi Laporan Duplikat | 🔴 P0 | A/G/U | Mengurangi tiket duplikat dengan mengarahkan pengguna untuk memberi dukungan |
| 3.3.4 | Pengurutan *Most Liked* | 🔴 P0 | A/G/U | Sorting feed aduan berdasarkan jumlah dukungan terbanyak |

### 3.4 Komentar Thread

| # | Fitur | Prioritas | Role | Deskripsi |
|---|---|---|---|---|
| 3.4.1 | Thread Komentar | 🔴 P0 | A/G/U | Diskusi/tanya jawab antara Pelapor, Agen, dan Admin pada `TicketDetailScreen` |
| 3.4.2 | Polling Realtime Lokal (`Timer.periodic`) | 🔴 P0 | A/G/U | Pembaruan komentar & counter dukungan berkala tiap ±5 detik + Drift `Stream` |
| 3.4.3 | Catatan Penanganan Agen | 🟡 P1 | G/A | Petugas memberikan pembaruan progres teknis melalui komentar |

### 3.5 Bukti Foto Lampiran

| # | Fitur | Prioritas | Role | Deskripsi |
|---|---|---|---|---|
| 3.5.1 | Upload Foto Bukti (1 Foto) | 🔴 P0 | U/A | Pilih 1 foto kerusakan via `image_picker` (format JPG/PNG saja) |
| 3.5.2 | Batasan Ukuran Maksimal 5MB | 🔴 P0 | - | Validasi lokal ukuran file maksimal 5MB sebelum disimpan |
| 3.5.3 | Preview Foto Lampiran | 🔴 P0 | A/G/U | Menampilkan foto lokal (`Image.file`) pada halaman detail aduan & form buat aduan |
| 3.5.4 | Image Storage Lokal (`path_provider`) | 🟡 P1 | - | Penyimpanan terstruktur ke `ApplicationDocumentsDirectory/ticket_photos/{id}.jpg` |

---

## 4. 🔍 Modul Pencarian, Filter & Infinite Scroll

| # | Fitur | Prioritas | Role | Deskripsi |
|---|---|---|---|---|
| 4.1 | Search Bar Terpusat | 🔴 P0 | A/G/U | Pencarian aduan berdasarkan kata kunci Judul dan Deskripsi |
| 4.2 | Filter Berdasarkan Status | 🔴 P0 | A/G/U | Menyaring aduan berdasarkan status (`Baru`, `Diproses`, `Selesai`, `Ditutup`) |
| 4.3 | Filter *Most Liked* | 🔴 P0 | A/G/U | Mengurutkan aduan dengan dukungan terbanyak di posisi teratas |
| 4.4 | Filter Berdasarkan Kategori | 🔴 P0 | A/G/U | Menyaring aduan berdasarkan kategori |
| 4.5 | Infinite Scroll Engine | 🔴 P0 | A/G/U | Pagination otomatis saat scroll mendekati akhir daftar |
| 4.6 | Urutan Aduan Selesai di Bawah | 🔴 P0 | A/G/U | Tiket `SELESAI` / `DITUTUP` selalu tampil di blok paling bawah feed |

---

## 5. 📈 Modul Monitoring & Statistik (Khusus Admin)

> **Note**: Admin fokus 100% pada **Monitoring & Pengelolaan Sistem** tanpa penugasan agen manual.

| # | Fitur | Prioritas | Role | Deskripsi |
|---|---|---|---|---|
| 5.1 | Monitoring Total & Status Aduan | 🔴 P0 | A | Monitoring visual akumulasi aduan baru, diproses, selesai, dan ditutup |
| 5.2 | Laporan Distribusi Per Kategori | 🟡 P1 | A | Sebaran aduan fasilitas berdasarkan lokasi & kategori |
| 5.3 | Manajemen Akun & Kategori | 🔴 P0 | A | Pengelolaan data master user (Admin, Agen, Pelapor) dan Kategori Fasilitas |

---

## 6. 🛠️ Modul Pengaturan & Sistem (Non-UI)

| # | Fitur | Prioritas | Deskripsi |
|---|---|---|---|
| 6.1 | Drift Migrations & Seeders | 🔴 P0 | Skema SQLite lokal & pre-populate data awal kampus |
| 6.2 | Local Auth & GoRouter Role Guard | 🔴 P0 | Manajemen sesi via `SharedPreferences` dan proteksi rute per role |
| 6.3 | File Upload Validation | 🔴 P0 | Validasi ekstensi foto (JPG, JPEG, PNG) & ukuran maksimal 5MB |
| 6.4 | Dynamic Badge & Guide Dialogs | 🔴 P0 | Helper `StatusBadge` (`✓ Selesai`) serta `GuideDialog` & `ContactDialog` |
| 6.5 | Local Polling Engine | 🟡 P1 | Reactive Drift `Stream` + `Timer.periodic` 5 detik |
| 6.6 | Database Export / Backup | 🟡 P1 | Ekspor file database SQLite/JSON ke penyimpanan lokal (opsional) |

---

## 🗓️ Roadmap Pengembangan (Flutter)

### Phase 1 — Core MVP (Flutter Standalone)
- Setup proyek Flutter, Drift Database (5 tabel + Seeder), & `SharedPreferences` (`SessionManager`)
- `GoRouter` dengan Role Guard & `AdaptiveScaffold`
- Design System M3 (`app_theme.dart`, `TicketCard`, `StatusBadge`, `MostLikedButton`)
- Feed Publik (*Infinite Scroll*, *Most Liked*, blok `SELESAI` di bawah), Detail Tiket, & Komentar Polling
- Form Buat Aduan + 1 Foto Lokal (`image_picker` + `path_provider`)
- Linear Auto-Claim Agen, Profil (*Aduan Saya*), & Monitoring Admin

### Phase 2 — UX Refinements & QA
- Optimasi kompresi gambar lokal & transisi animasi Flutter
- `GuideDialog`, `ContactDialog`, `SkeletonLoading`, `EmptyState`, & `ErrorState`
- Unit testing DAO/Repository, `flutter analyze`, & verifikasi responsivitas (`360dp`–`840dp+`)
