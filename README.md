# TiketBantu Mobile (Flutter)

Aplikasi helpdesk dan pengaduan fasilitas kampus publik berbasis **Flutter (Offline-First / Standalone)** dengan mekanisme urgensi publik ***Most Liked***.

## Fitur Utama
- **Multi-Role & Proteksi Rute**: 3 role (*Pelapor*, *Agen*, *Admin*) dengan Login/Register lokal dan `GoRouter` guard.
- **Feed Publik Adaptif**: Layout responsif HP–tablet–desktop, *infinite scroll*, pencarian, dan filter (status, kategori, sort).
- **Urgensi Publik (*Most Liked*)**: Tombol *"Saya Juga Mengalami"* menaikkan prioritas aduan otomatis; tiket `✓ Selesai` / `Ditutup` dikelompokkan di bawah.
- **Pengajuan Aduan + Foto Lokal**: Form aduan dengan lampiran maksimal 1 foto (JPG/PNG, ≤5 MB) tersimpan di perangkat.
- **Auto-Claim, Status & Komentar**: Agen mengklaim tiket `Baru` secara mandiri, memperbarui status linear, dan berdiskusi via komentar.
- **Profil & Admin Monitoring**: Statistik pengguna, *Aduan Saya*, dashboard agregasi kategori/status Admin, manajemen akun/kategori, serta *soft delete*.

## Tech Stack
- **Framework**: Flutter & Dart (Material Design 3 — *Campus Glass*)
- **State Management & DI**: Riverpod
- **Database Lokal**: Drift (SQLite — 6 tabel berelasi + seeder)
- **Navigasi & Sesi**: GoRouter & SharedPreferences
- **Media & Penyimpanan**: `image_picker` & `path_provider`

## Cara Menjalankan

```bash
cd tiketbantu_flutter
flutter pub get
flutter analyze
flutter test
flutter run
```

## Akun Demo (Data Seeder)

| Role | Email | Password |
|---|---|---|
| **Pelapor** | `budi.santoso@kampus.ac.id` | `hash_pelapor_1` |
| **Agen** | `agus.agen@kampus.ac.id` | `hash_agen_1` |
| **Admin** | `admin.sarpras@kampus.ac.id` | `hash_admin_1` |

## Tim Pengembang (Informatika UNSOED · 2026)
- **Pancar** — Fondasi Data (Drift), `GoRouter` Guard & Admin Stats
- **Alzeena** — Design System *Campus Glass*, Layout Adaptif & Komponen UI
- **Satria** — Feed Publik, Filter Dinamis, *Most Liked* & Komentar Real-Time
- **Syafa** — Autentikasi UI, Form Aduan (+Foto), Profil & Admin Dashboard

Dokumentasi lengkap dan pembagian kerja tersedia di [`tiketbantu_flutter/docs/flutter_docs/`](tiketbantu_flutter/docs/flutter_docs/PEMBAGIAN_KERJA_TiketBantu.md).
