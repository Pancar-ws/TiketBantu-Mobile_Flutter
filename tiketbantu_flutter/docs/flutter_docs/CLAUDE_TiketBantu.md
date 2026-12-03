# CLAUDE.md — Aturan Utama & Pedoman Pengembangan TiketBantu Mobile (Flutter)

## 👥 Tim Pengembangan & Pembagian Peran (4 Orang)

| Peran | Nama | Fokus Utama | Dokumen Referensi |
|---|---|---|---|
| **Lead Architect & Core Infra** | Pancar | Arsitektur MVVM/Riverpod, Drift DB, GoRouter & DI | [ARCHITECTURE_TiketBantu.md](file:///d:/Organize/Projects/Mobile%20Project/TiketBantu-Mobile_Flutter/tiketbantu_flutter/docs/flutter_docs/ARCHITECTURE_TiketBantu.md) |
| **UI/UX & Widget Specialist** | Anggota 2 | Design System M3, Adaptive Layout & Reusable Widgets | [DESIGN_TiketBantu.md](file:///d:/Organize/Projects/Mobile%20Project/TiketBantu-Mobile_Flutter/tiketbantu_flutter/docs/flutter_docs/DESIGN_TiketBantu.md) |
| **Feature Engineer 1** | Satria | Feed, Most Liked, Detail Tiket & Polling Komentar | [FEATURES_TiketBantu.md](file:///d:/Organize/Projects/Mobile%20Project/TiketBantu-Mobile_Flutter/tiketbantu_flutter/docs/flutter_docs/FEATURES_TiketBantu.md) |
| **Feature Engineer 2** | Anggota 4 | Auth Multi-Role, Form Aduan + Foto, Profil & Monitoring | [APP_FLOW_TiketBantu.md](file:///d:/Organize/Projects/Mobile%20Project/TiketBantu-Mobile_Flutter/tiketbantu_flutter/docs/flutter_docs/APP_FLOW_TiketBantu.md) |

<!-- INTERNAL ONLY – dokumen ini menjadi acuan pedoman AI dan seluruh pengembang proyek -->

---

## 🎯 Tentang Proyek

**TiketBantu Mobile** adalah Sistem Helpdesk & Pengaduan Fasilitas Kampus publik berbasis **Flutter (Dart)** dengan penyimpanan data permanen lokal menggunakan **Drift (SQLite)** dan manajemen sesi lokal menggunakan **SharedPreferences** (*Standalone Offline-First / No Backend*).

Aplikasi menggantikan model birokrasi penanganan manual dengan sistem **Urgensi Publik (Most Liked)**, di mana aduan yang paling banyak didukung civitas akademika ("Saya Juga Mengalami") akan diprioritaskan di feed secara otomatis.

### Dokumen Sumber Kebenaran (Sources of Truth):
* `FEATURES_TiketBantu.md` — Spesifikasi Lengkap Modul & Prioritas Fitur
* `APP_FLOW_TiketBantu.md` — Alur Navigasi Antar-Layar & Route Graph (`GoRouter`)
* `ARCHITECTURE_TiketBantu.md` — Arsitektur MVVM/Riverpod, Skema Drift SQLite & State Flow
* `DESIGN_TiketBantu.md` — Spesifikasi Material 3 (M3), Tokens, & Layout Adaptif Flutter
* `Outline TiketBantu - 4 Anggota (Flutter).md` — Master Timeline, Flowchart & Pembagian Tugas Seimbang

---

## 🏗️ Tech Stack (Flutter)

| Layer | Teknologi | Keterangan |
|---|---|---|
| **Platform & Bahasa** | Flutter + Dart | Cross-platform mobile (Android/iOS), Null-Safety |
| **UI Framework** | Flutter Material Design 3 | `ThemeData(useMaterial3: true)`, `LayoutBuilder` Adaptive UI |
| **Arsitektur & State** | Clean MVVM + Riverpod (UDF) | `Notifier` / `AsyncNotifier`, `AsyncValue<T>` |
| **Persistensi Data** | Drift (SQLite) | SQLite lokal type-safe (`users`, `tickets`, `categories`, `ticket_supports`, `comments`) |
| **Manajemen Sesi** | `shared_preferences` | Penyimpanan `userId`, `role`, dan token sesi lokal |
| **Asynchronous & Polling** | Dart `Stream` & `Timer.periodic` | Reactive Drift `Stream` + polling komentar berkala (±5 detik) |
| **Penyimpanan Foto** | `image_picker` + `path_provider` | Direktori privat (`ApplicationDocumentsDirectory/ticket_photos/{id}.jpg`), maks 1 foto |
| **Image Loading** | `Image.file` | Render foto lampiran langsung dari path file lokal |
| **Navigasi** | `go_router` | Declarative routing + *role-based redirect guard* |
| **Dependency Injection** | Riverpod `Providers` | Injeksi `AppDatabase`, DAO, `SessionManager`, & Repositories |

---

## 📁 Struktur Repositori Flutter

```text
tiketbantu_flutter/
├── docs/
│   └── flutter_docs/                 # Dokumentasi lengkap versi Flutter
├── lib/
│   ├── core/
│   │   ├── constants/                # Role, TicketStatus, AppStrings
│   │   ├── router/                   # app_router.dart (GoRouter + Role Guard)
│   │   ├── theme/                    # app_colors.dart, app_typography.dart, app_theme.dart
│   │   ├── utils/                    # file_helper.dart, validators.dart, date_formatter.dart
│   │   └── widgets/                  # AppButton, AppTextField, AppTopBar, StatusBadge, AdaptiveScaffold
│   ├── data/
│   │   ├── local/                    # app_database.dart (Drift), tables/, daos/, seeder.dart
│   │   ├── preferences/              # session_manager.dart
│   │   └── repositories/             # Implementasi Repository
│   ├── domain/
│   │   ├── models/                   # Domain Models (User, Ticket, Category, Comment)
│   │   └── repositories/             # Abstract Repository Interfaces
│   ├── features/
│   │   ├── auth/                     # LoginScreen, RegisterScreen, AuthNotifier
│   │   ├── feed/                     # FeedScreen, FeedNotifier, TicketCard, FilterDrawer
│   │   ├── ticket_detail/            # TicketDetailScreen, DetailNotifier, CommentSection
│   │   ├── create_ticket/            # CreateTicketScreen, EditTicketScreen, CreateNotifier
│   │   ├── profile/                  # ProfileScreen, MyTicketsScreen, UserStatsCard, QuickShortcuts
│   │   └── admin/                    # MonitoringScreen, UserManagementScreen, AdminNotifier
│   ├── providers.dart                # Global Riverpod Providers
│   └── main.dart                     # Entry point & ProviderScope
└── pubspec.yaml
```

---

## 🔐 Matriks Akses Pengguna (3 Role)

| Fitur / Akses | Pelapor (User) | Agen (Petugas) | Admin |
|---|:---:|:---:|:---:|
| **Pendaftaran Mandiri (Register)** | ✅ (Default) | ❌ (Dibuat Admin) | ❌ (Dibuat Admin) |
| **Login Multi-Role** | ✅ | ✅ | ✅ |
| **Lihat Feed Publik & Search** | ✅ (Sort Default: Terbaru) | ✅ (Sort Default: Most Liked) | ✅ |
| **Dukungan "Saya Juga Mengalami"** | ✅ | ✅ | ✅ |
| **Buat Aduan Publik (+1 Foto)** | ✅ | ❌ | ✅ |
| **Linear Auto-Claim Tiket** | ❌ | ✅ (First-Come-First-Served) | ❌ |
| **Pembaruan Status Penanganan** | ❌ | ✅ (`Baru` → `Diproses` → `Selesai`/`Ditutup`) | ❌ |
| **Komentar pada Thread Aduan** | ✅ | ✅ | ✅ |
| **Pure Monitoring & Statistik** | ❌ | ❌ | ✅ |
| **Soft Delete & Kelola Kategori/Akun** | ❌ | ❌ | ✅ |

---

## ⚙️ Aturan Pengembangan Kode (Development Rules)

### 1. General Rules
* **Bahasa Kode**: Seluruh nama variabel, fungsi, class, file, table, dan commit message wajib menggunakan **Bahasa Inggris**.
* **Bahasa Antarmuka (UI)**: Seluruh label tombol, placeholder, judul layar, teks pesan, dan dialog wajib menggunakan **Bahasa Indonesia**.
* **Offline-First & Standalone**: Semua data disimpan di Drift (SQLite) lokal dan sesi disimpan di `SharedPreferences`. Tidak ada jaringan backend eksternal.

### 2. UI / Flutter Rules
* **Stateless & UDF**: Utamakan `ConsumerWidget` / widget terstruktur. Seluruh state bisnis dikelola oleh Riverpod `Notifier` / `AsyncNotifier`.
* **Design Tokens M3**: Wajib menggunakan `Theme.of(context).colorScheme` dan konstanta di `app_colors.dart` / `app_theme.dart`. Hindari *hardcoded colors*.
* **Adaptive Navigation**:
  * Pelapor: Feed, Buat Aduan, Profil.
  * Agen: Feed, Profil.
  * Admin: Feed, Buat Aduan, Monitoring, Profil.
  * *Catatan*: Layar **"Aduan Saya"** dibuka dari dalam layar Profil (`QuickShortcutsCard`), bukan sebagai item Bottom Navigation utama.
* **Urutan Feed**: Aduan aktif (`BARU`, `DIPROSES`) tampil di atas. Aduan yang sudah `SELESAI` / `DITUTUP` **wajib selalu berada di blok paling bawah feed** dan diberi indikator **Badge Centang Hijau (`✓ Selesai`)**.
* **Feedback Pengguna**: Gunakan **Material 3 `SnackBar`** (`ScaffoldMessenger`). Dilarang mengimplementasikan Push Notification / Email.

### 3. Data & Storage Rules
* **Query Reaktif**: Gunakan `Stream<List<Ticket>>` pada Drift DAO agar UI otomatis ter-update saat data SQLite berubah.
* **Penyimpanan Foto**: Salin file foto ke direktori dokumen aplikasi (`getApplicationDocumentsDirectory()`) di subfolder `ticket_photos/{id}.jpg`. Simpan path string-nya ke kolom `imageUrl` di tabel `tickets`.

---

## 🚫 Batasan Mutlak & Larangan Keras (Anti-Patterns)

1. **JANGAN membuat atau menghubungkan backend service terpisah** (REST API, `dio`, `http`, Firebase, Supabase, Laravel, Express, dsb.) — proyek ini adalah aplikasi **Flutter Standalone Offline-First**.
2. **JANGAN menambahkan kolom manual priority** (`LOW`/`MEDIUM`/`HIGH`) pada tiket — tingkat urgensi murni ditentukan otomatis oleh jumlah dukungan civitas akademika (*Most Liked*).
3. **JANGAN membuat fitur penugasan tiket manual oleh Admin** — Agen mengambil tiket secara mandiri (*Linear Auto-Claim / First-Come-First-Served*).
4. **JANGAN membuat fitur upload multi-file atau format dokumen** (PDF, DOCX, ZIP) — lampiran dibatasi maksimal **1 foto** (JPG/PNG, ukuran maks. 5MB).
5. **JANGAN menambahkan modul Notifikasi Email, Push Notifications (FCM), atau SLA Tracker** — di luar cakupan sistem MVP.
6. **JANGAN menempatkan menu "Aduan Saya" sebagai item Bottom Navigation utama** — harus diakses melalui layar Profil pengguna.
7. **JANGAN menampilkan tiket yang berstatus `SELESAI` / `DITUTUP` bercampur acak di atas tiket aktif** — tiket selesai selalu dikelompokkan di bagian terbawah feed.
