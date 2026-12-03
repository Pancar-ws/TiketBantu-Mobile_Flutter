# 📋 Outline Pengembangan TiketBantu Mobile — Versi Flutter (Tim 4 Anggota)

Dokumen ini memuat pemetaan teknologi, pembagian tugas (*Job Description*) yang adil dan seimbang, *Timeline* pengembangan 4 minggu, serta *Flowchart* alur kerja teknis untuk masing-masing dari **4 anggota tim** pengembang aplikasi **TiketBantu Mobile** berbasis **Flutter (Dart)**.

Aplikasi dibangun menggunakan **Flutter (Material Design 3 Adaptive)** dengan arsitektur **Clean MVVM / Feature-First + Unidirectional Data Flow (UDF)**, persistensi lokal **Drift (SQLite)**, manajemen sesi **SharedPreferences**, dan navigasi **GoRouter** tanpa backend eksternal (*Offline-First / Standalone*).

---

## 🔄 Ringkasan Perubahan dari Versi Android Native ke Flutter

| Aspek | Versi Lama (Android Native) | Versi Baru (Flutter) |
|---|---|---|
| **Bahasa & Framework** | Kotlin + Jetpack Compose | Dart + Flutter SDK (Material 3) |
| **State Management & UDF** | `ViewModel` + `StateFlow` + `UiState<T>` | **Riverpod** (`AsyncNotifier` / `Notifier`) + `AsyncValue<T>` |
| **Database Lokal** | Room Database (SQLite) | **Drift** (Type-safe SQLite + Reactive `Stream`) |
| **Manajemen Sesi** | Jetpack DataStore Preferences | **SharedPreferences** (`SessionManager`) |
| **Navigasi & Guard** | Navigation Compose (`@Serializable`) | **GoRouter** (`redirect` guard berbasis role) |
| **List & Lazy Loading** | `LazyColumn(key = ...)` | `ListView.builder` + `ValueKey(ticket.id)` + `ScrollController` |
| **Polling & Async** | Kotlin Coroutines (`delay(5000)`) | Dart `Stream` / `Timer.periodic(Duration(seconds: 5))` |
| **Foto & Penyimpanan** | Compose PhotoPicker + `filesDir` | `image_picker` + `path_provider` (`ApplicationDocumentsDirectory`) |
| **Fitur Tambahan** | Terpisah di bagian bawah sebagai catatan | **Sudah diintegrasikan merata** ke tugas masing-masing anggota |

---

## 🎯 Pemetaan 6 Aspek Teknis (Flutter)

| No | Materi Teknis Wajib | Penerapan Konkret pada TiketBantu Flutter | Penanggung Jawab Utama |
|---|---|---|---|
| **1** | **Widget & Adaptive Layout** | Penggunaan `Column`, `Row`, `Stack`, `Expanded`, `LayoutBuilder`, dan responsivitas breakpoints (`<600px` 1 kolom, `600-839px` 2 kolom, `>=840px` dashboard 2 kolom). | **Anggota 2** & **Anggota 4** |
| **2** | **Material Design 3 (M3)** | Penerapan `ThemeData(useMaterial3: true)`, `ColorScheme`, `TextTheme`, komponen M3 (`FilledButton`, `OutlinedTextField`, `Card`, `FilterChip`), serta `StatusBadge` (`✓ Selesai`). | **Anggota 2** |
| **3** | **State Management & UDF** | Pola *Unidirectional Data Flow* (UDF) menggunakan **Riverpod** (`Notifier` / `AsyncNotifier`), pemisahan state UI dan logika bisnis, serta *reactive stream* dari Drift. | **Satria** & **Anggota 4** |
| **4** | **Lazy Lists & Pagination** | Penggunaan `ListView.builder` dengan `ValueKey`, *infinite scroll* berbasis `ScrollController`, `RefreshIndicator` (pull-to-refresh), dan blok tiket selesai di posisi terbawah. | **Satria** |
| **5** | **Clean Architecture (MVVM)** | Struktur modular (`core`, `data`, `features`), `AppDatabase` (Drift), `Repository` abstraction, `UiState` / `AsyncValue`, serta Dependency Injection via Riverpod Providers. | **Pancar** *(Lead Architect)* |
| **6** | **GoRouter & Role Guard** | Navigasi multi-screen (9 rute: Login, Register, Feed, Detail, Buat Aduan, Aduan Saya, Profil, Monitoring, User Management) dengan `GoRouter`, parameter `ticketId`, dan proteksi rute per role. | **Pancar** *(Lead Architect)* |

---

## 👥 Struktur Tim & Pembagian Peran (Adil & Seimbang)

Setiap anggota memegang **6 deliverable utama** dengan bobot teknis yang setara di seluruh fase (Minggu 1 s.d. Minggu 4):

| No | Nama / Role | Fokus Utama | Bobot & Area Tanggung Jawab |
|---|---|---|---|
| **1** | **Pancar**<br>(*Lead Architect & Core Infra*) | Fondasi Proyek, Drift DB, GoRouter & QA | Setup struktur Flutter & `pubspec.yaml`, Skema Drift 5 tabel + Seeder, State Engine & DI Providers, GoRouter + Role Guard, Unit Test DB/Repo, & Build APK/AAB. |
| **2** | **Anggota 2**<br>(*UI/UX & Flutter Widget Specialist*) | Design System M3, Komponen & Adaptive Layout | Theme Tokens M3 (`ColorScheme`, `TextTheme`), Navigasi UI (`AppTopBar`, `BottomNavBar` per role), `TicketCard` & `MostLikedButton`, Adaptive Layout 2 kolom, Komponen Profil & Dialog (`QuickShortcutsCard`, `UserStatsCard`, `GuideDialog`), & UI/Accessibility QA. |
| **3** | **Satria**<br>(*Feature Engineer — Feed, Detail & Polling*) | Feed Publik, Filter, Detail Tiket & Polling | Domain Models & Repository Interfaces, `FeedScreen` (`ListView.builder` + Infinite Scroll), Sorting *Most Liked* + Blok `Selesai` di bawah, Search & Dynamic Filter Chips, `TicketDetailScreen` + Toggle Dukungan, serta Thread Komentar (Polling 5 detik) & Update Status Agen. |
| **4** | **Anggota 4**<br>(*Feature Engineer — Auth, Form, Profile & Admin*) | Auth, Form Aduan + Foto, Profil & Monitoring | `SessionManager` (`SharedPreferences`), `LoginScreen` & `RegisterScreen` (3 role), `CreateTicketScreen` & `EditTicketScreen`, `image_picker` (1 foto ≤5MB ke lokal), `ProfileScreen` + `MyTicketsScreen` + Claim Tugas Agen, serta `MonitoringScreen` & `UserManagementScreen` (Admin). |

---

## 📅 Master Timeline Pengembangan (4 Minggu / 1 Bulan)

```mermaid
gantt
    title Master Timeline Pengembangan TiketBantu Flutter
    dateFormat  YYYY-MM-DD
    section Minggu 1: Fondasi & Setup
    Setup Flutter, Drift DB & Seeder (Pancar)       :a1, 2026-10-05, 7d
    Design System M3 & ThemeData (Anggota 2)        :a2, 2026-10-05, 7d
    Domain Models & Repo Interfaces (Satria)        :a3, 2026-10-07, 5d
    SessionManager & Auth Logic (Anggota 4)         :a4, 2026-10-07, 5d
    section Minggu 2: Core Widgets & Screens
    GoRouter, Role Guard & DI (Pancar)              :b1, 2026-10-12, 7d
    Core Components & AppNavBars (Anggota 2)        :b2, 2026-10-12, 7d
    FeedScreen, Infinite Scroll & Sort (Satria)     :b3, 2026-10-14, 5d
    Login, Register & CreateTicket (Anggota 4)      :b4, 2026-10-14, 5d
    section Minggu 3: Integrasi Fitur & Interaksi
    Repo Implementation & Error State (Pancar)      :c1, 2026-10-19, 7d
    Adaptive 2-Col, Cards & Dialogs (Anggota 2)     :c2, 2026-10-19, 7d
    DetailScreen, Like & Polling 5s (Satria)        :c3, 2026-10-19, 7d
    Image Picker, Profile & Monitoring (Anggota 4)  :c4, 2026-10-19, 7d
    section Minggu 4: Polishing, Testing & QA
    Code Review, Unit Test & Build (Pancar)         :d1, 2026-10-26, 7d
    UI Sanity Check & Accessibility (Anggota 2)     :d2, 2026-10-26, 7d
    Bug Fixing & Feed Performance (Satria)          :d3, 2026-10-26, 7d
    Admin Stats QA, Claim Flow & Demo (Anggota 4)   :d4, 2026-10-26, 7d
```

---

## 📌 Rincian Job Description & Alur Kerja Tiap Anggota

### 1. Anggota 1: Pancar (*Lead Architect & Core Infrastructure*)

| No | Fokus Kerja | Rincian Tugas | Deliverable & Output | Target Waktu |
|---|---|---|---|---|
| **1.1** | **Project Setup & Struktur Folder** | Inisialisasi proyek `flutter create tiketbantu_flutter`, konfigurasi `pubspec.yaml` (`flutter_riverpod`, `drift`, `sqlite3_flutter_libs`, `go_router`, `shared_preferences`, `image_picker`, `path_provider`), dan setup struktur `lib/core`, `lib/data`, `lib/features`. | Struktur proyek bersih dan siap dikerjakan paralel oleh 4 orang. | Minggu 1 (Hari 1–3) |
| **1.2** | **Drift Database & Seeder** | Membuat skema 5 tabel SQLite (`users`, `categories`, `tickets`, `ticket_supports`, `comments`), relasi *Foreign Key*, `UNIQUE(ticket_id, user_id)`, serta *pre-populate seeder* data awal kampus. | `app_database.dart` & DAO reactive (`Stream`) siap pakai. | Minggu 1 (Hari 4–7) |
| **1.3** | **GoRouter & Role Guard** | Mengonfigurasi 9 rute navigasi (`Login`, `Register`, `Feed`, `CreateTicket`, `TicketDetail/:id`, `MyTickets`, `Profile`, `Monitoring`, `UserManagement`) lengkap dengan `redirect` guard berbasis role & status login. | `app_router.dart` yang aman dan anti-crash. | Minggu 2 (Hari 8–11) |
| **1.4** | **State Engine & DI Providers** | Membuat standar `UiState` / `AsyncValue` helper, global Riverpod providers untuk `AppDatabase`, DAO, dan `SessionRepository`. | `providers.dart` untuk injeksi dependensi seragam. | Minggu 2 (Hari 12–14) |
| **1.5** | **Repository Integration** | Mengimplementasikan kontrak `TicketRepository`, `UserRepository`, `CommentRepository` yang menghubungkan Drift DAO ke Riverpod Notifier dengan *error handling* terstandar. | Layer `data/repositories` lengkap & teruji. | Minggu 3 (Hari 15–21) |
| **1.6** | **Code Review, Unit Test & Release** | Menjalankan `flutter analyze`, menulis unit test untuk DAO & logika *Most Liked* / *Linear Claim*, melakukan PR review, serta build `flutter build apk --release`. | Kode bebas regresi dan APK siap demo. | Minggu 4 (Hari 22–28) |

```mermaid
flowchart LR
    P1[Setup Flutter & pubspec] --> P2[Drift 5 Tabel & Seeder]
    P2 --> P3[GoRouter & Role Guard]
    P3 --> P4[DI Providers & Repo Impl]
    P4 --> P5[Unit Test, Review & Build APK]
```

---

### 2. Anggota 2: Anggota 2 (*UI/UX Designer & Flutter Widget Specialist*)

| No | Fokus Kerja | Rincian Tugas | Deliverable & Output | Target Waktu |
|---|---|---|---|---|
| **2.1** | **Design System M3 Tokens** | Menerjemahkan `DESIGN_TiketBantu.md` ke `app_colors.dart` (Primary `#2563EB`, Secondary `#06B6D4`, Tertiary `#10B981`, Status colors), `app_typography.dart`, `app_spacing.dart` (4px/8px), dan `app_theme.dart`. | Tema M3 konsisten tanpa *hardcoded colors*. | Minggu 1 (Hari 1–7) |
| **2.2** | **Core Form & Nav Widgets** | Membuat widget *reusable*: `AppButton`, `AppTextField`, `AppTopBar` (tanpa ikon notifikasi), `AppBottomNavBar` (adaptif 3 role), dan `StatusBadge` (`Baru`, `Diproses`, `✓ Selesai`, `Ditutup`). | Paket `core/widgets/` siap dipakai seluruh tim. | Minggu 2 (Hari 8–11) |
| **2.3** | **Feed & Support Widgets** | Membuat `TicketCard` (header avatar, judul, deskripsi 2 baris, *location pill*, preview 1 foto, footer counter), `MostLikedButton` (toggle "Saya Juga Mengalami"), `InitialsAvatar`, dan `TagChip`. | Komponen utama Feed & Detail siap integrasi. | Minggu 2 (Hari 12–14) |
| **2.4** | **Adaptive Layout 2 Kolom** | Membuat wrapper responsif dengan `LayoutBuilder` sesuai breakpoints M3 (`<600px` single-column + BottomNav, `600-839px` 2-col + Rail, `>=840px` 2-col Dashboard + Drawer). | `AdaptiveScaffold` & `ResponsiveDashboardLayout`. | Minggu 3 (Hari 15–18) |
| **2.5** | **Profile Cards & Dialogs** | Membuat komponen UI tambahan: `UserStatsCard`, `QuickShortcutsCard`, `HelpAndInfoCard`, `LogoutCard`, `GuideDialog`, `ContactDialog`, serta state `SkeletonLoading`, `EmptyState`, & `ErrorState`. | Seluruh kartu & modal dialog di Profil/Bantuan selesai. | Minggu 3 (Hari 19–21) |
| **2.6** | **UI Sanity Check & A11y QA** | Memastikan *touch target* minimal `48x48dp`, kontras teks >= 4.5:1, tidak ada *RenderFlex overflow* di resolusi `360px`–`840px+`, dan verifikasi Snackbar/Toast. | Checklist UI `DESIGN_TiketBantu.md` terpenuhi 100%. | Minggu 4 (Hari 22–28) |

```mermaid
flowchart LR
    D1[Tokens M3 & ThemeData] --> D2[AppTopBar, BottomNav & Badges]
    D2 --> D3[TicketCard & MostLikedButton]
    D3 --> D4[Adaptive Layout 2-Kolom]
    D4 --> D5[Profile Cards & Dialogs]
    D5 --> D6[Responsive & A11y QA]
```

---

### 3. Anggota 3: Satria (*Feature Engineer — Feed, Detail & Polling*)

| No | Fokus Kerja | Rincian Tugas | Deliverable & Output | Target Waktu |
|---|---|---|---|---|
| **3.1** | **Domain Models & Contracts** | Mendefinisikan model domain bersih (`User`, `Category`, `Ticket`, `TicketSupport`, `Comment`, enum `Role` & `TicketStatus`) beserta interface repository-nya. | Folder `domain/models` & `domain/repositories`. | Minggu 1 (Hari 3–7) |
| **3.2** | **FeedScreen & Infinite Scroll** | Mengimplementasikan `FeedScreen` dengan `ListView.builder` (`ValueKey(ticket.id)`), pagination (*infinite scroll* via `ScrollController`), `RefreshIndicator`, dan *state* loading/kosong. | Halaman Feed Publik berjalan mulus. | Minggu 2 (Hari 8–12) |
| **3.3** | **Sorting Most Liked & Blok Selesai** | Menerapkan aturan pengurutan default per role (Pelapor: *Terbaru*, Agen: *Most Liked*), serta logika wajib mengelompokkan tiket `SELESAI` / `DITUTUP` di **blok paling bawah feed**. | Query & logic pengurutan Feed sesuai spesifikasi. | Minggu 2 (Hari 12–14) |
| **3.4** | **Search & Dynamic Filters** | Menghubungkan `SearchBar` (cari judul/deskripsi) dan `FilterChip` (Status, Kategori, *Most Liked*) di sidebar/drawer kanan langsung ke query Drift lokal. | Fitur pencarian & filter real-time berfungsi penuh. | Minggu 3 (Hari 15–17) |
| **3.5** | **TicketDetail & Most Liked Toggle** | Membuat `TicketDetailScreen` (read-only info, preview foto lokal, riwayat penanganan) + fitur satu-klik **"Saya Juga Mengalami"** yang memperbarui tabel `ticket_supports` secara instan. | Halaman Detail & counter dukungan reaktif. | Minggu 3 (Hari 18–20) |
| **3.6** | **Thread Komentar, Polling & Status** | Membuat thread komentar + *polling* lokal berkala (`Timer.periodic` 5 detik / Drift `Stream`), dropdown ubah status linear Agen (`BARU -> DIPROSES -> SELESAI/DITUTUP`), serta optimasi performa scroll. | Interaksi komentar, polling, & update status lancar. | Minggu 3–4 (Hari 21–28) |

```mermaid
flowchart LR
    S1[Domain Models & Contracts] --> S2[FeedScreen & Infinite Scroll]
    S2 --> S3[Most Liked & Blok Selesai Bawah]
    S3 --> S4[Search & Filter Chips]
    S4 --> S5[DetailScreen & Toggle Dukungan]
    S5 --> S6[Komentar, Polling 5s & Status]
```

---

### 4. Anggota 4: Anggota 4 (*Feature Engineer — Auth, Form, Profile & Admin*)

| No | Fokus Kerja | Rincian Tugas | Deliverable & Output | Target Waktu |
|---|---|---|---|---|
| **4.1** | **SessionManager (SharedPrefs)** | Membangun `SessionManager` menggunakan `shared_preferences` untuk menyimpan token sesi lokal, `userId`, `role`, serta fungsi *clear session* saat logout. | Manajemen sesi persisten lokal siap dipakai Guard. | Minggu 1 (Hari 3–7) |
| **4.2** | **Auth Screens (Login & Register)** | Membuat `LoginScreen` (multi-role: Pelapor, Agen, Admin) dan `RegisterScreen` (role default `PELAPOR`, field Nama, NIM/NIP, Email, Password) lengkap dengan validasi inline & toggle password. | Alur Auth lengkap dengan feedback Snackbar/error. | Minggu 2 (Hari 8–12) |
| **4.3** | **Create & Edit Ticket Form** | Membuat `CreateTicketScreen` (Judul, Kategori dropdown, Lokasi Gedung/Lantai/Ruangan, Deskripsi) serta fitur edit aduan khusus jika status masih `BARU`. | Form pengaduan tervalidasi & tersimpan ke Drift. | Minggu 2 (Hari 12–14) |
| **4.4** | **Image Picker & Local File** | Integrasi `image_picker` (1 foto opsional, validasi format JPG/PNG dan ukuran `<= 5MB`), menyalin file ke `getApplicationDocumentsDirectory()/ticket_photos/{id}.jpg`, plus preview & tombol hapus. | Penyimpanan lampiran 1 foto lokal tanpa backend. | Minggu 3 (Hari 15–17) |
| **4.5** | **Profile, MyTickets & Claim Agen** | Membuat `ProfileScreen` (integrasi `UserStatsCard`, `QuickShortcutsCard`, `HelpAndInfoCard`, `LogoutCard`), `MyTicketsScreen`, serta tombol **Klaim Aduan Ini** khusus Agen pada tiket `BARU` dengan dialog konfirmasi. | Profil, Aduan Saya, & Linear Auto-Claim Agen selesai. | Minggu 3 (Hari 18–21) |
| **4.6** | **Admin Monitoring & QA Demo** | Membuat `MonitoringScreen` (statistik agregat total, per status, per kategori dari Drift) & `UserManagementScreen` (kelola akun, kategori, soft-delete `deletedAt`), lalu verifikasi skenario demo 3 role. | Dashboard Admin & skenario presentasi siap demo. | Minggu 4 (Hari 22–28) |

```mermaid
flowchart LR
    F1[SessionManager SharedPrefs] --> F2[Login & Register Multi-Role]
    F2 --> F3[Create & Edit Ticket Form]
    F3 --> F4[Image Picker 1 Foto Lokal]
    F4 --> F5[Profile, MyTickets & Claim Agen]
    F5 --> F6[Admin Monitoring & Demo QA]
```

---

## 📁 Target Struktur Folder Proyek Flutter (`lib/`)

```text
tiketbantu_flutter/
├── docs/
│   └── flutter_docs/
│       └── Outline TiketBantu - 4 Anggota (Flutter).md
├── lib/
│   ├── core/
│   │   ├── constants/        # Role, TicketStatus, AppStrings
│   │   ├── router/           # app_router.dart (GoRouter + Role Guard)
│   │   ├── theme/            # app_colors.dart, app_typography.dart, app_theme.dart
│   │   ├── utils/            # file_helper.dart, date_formatter.dart, validators.dart
│   │   └── widgets/          # AppButton, AppTextField, AppTopBar, StatusBadge, AdaptiveScaffold
│   ├── data/
│   │   ├── local/            # app_database.dart (Drift), tables/, daos/, seeder.dart
│   │   ├── preferences/      # session_manager.dart (SharedPreferences)
│   │   └── repositories/     # Implementasi Repository
│   ├── domain/
│   │   ├── models/           # User, Ticket, Category, Comment, TicketSupport
│   │   └── repositories/     # Abstract Repository Interfaces
│   ├── features/
│   │   ├── auth/             # LoginScreen, RegisterScreen, AuthNotifier
│   │   ├── feed/             # FeedScreen, FeedNotifier, TicketCard, FilterDrawer
│   │   ├── ticket_detail/    # TicketDetailScreen, DetailNotifier, CommentSection
│   │   ├── create_ticket/    # CreateTicketScreen, EditTicketScreen, CreateNotifier
│   │   ├── profile/          # ProfileScreen, MyTicketsScreen, UserStatsCard, QuickShortcuts
│   │   └── admin/            # MonitoringScreen, UserManagementScreen, AdminNotifier
│   ├── providers.dart        # Global Riverpod Providers (DI)
│   └── main.dart             # Entry point & ProviderScope
└── pubspec.yaml
```

---

## ✅ Aturan Konsistensi Tim (Anti-Patterns Flutter)

1. **Tetap Offline-First (No Backend)**: Jangan menambahkan `http` / `dio` / Firebase / backend eksternal; seluruh data berasal dari Drift SQLite lokal & `SharedPreferences`.
2. **Tanpa Prioritas Manual**: Jangan menambahkan kolom `LOW/MEDIUM/HIGH`; urgensi ditentukan otomatis oleh jumlah dukungan (*Most Liked*).
3. **Tanpa Assignment Manual Admin**: Agen melakukan *self-claim* langsung pada tiket berstatus `BARU`.
4. **Lampiran Maksimal 1 Foto**: Hanya 1 foto JPG/PNG (`<= 5MB`) yang disimpan di direktori internal aplikasi.
5. **Tiket Selesai Selalu di Bawah**: Tiket berstatus `SELESAI` / `DITUTUP` wajib dikelompokkan di bagian bawah feed dengan `✓ Selesai` badge.
6. **Bahasa Kode vs UI**: Penamaan class, variabel, dan file dalam **Bahasa Inggris**; seluruh teks UI, label, dialog, dan Snackbar dalam **Bahasa Indonesia**.
