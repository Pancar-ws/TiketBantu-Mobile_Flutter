# TiketBantu (Flutter)

Aplikasi helpdesk & pengaduan fasilitas kampus publik berbasis **Flutter (Offline-First / Standalone)**.  
Stack: **Drift (SQLite)**, **Riverpod**, **GoRouter**, **SharedPreferences**, **image_picker**, **path_provider**, pola **Clean MVVM + UDF**, dan **Material Design 3 (*Campus Glass*)**.

## Menjalankan

```bash
cd tiketbantu_flutter
flutter pub get
flutter analyze
flutter test
flutter run
```

## Pembagian kerja (10 Fitur — Skema `2 + 2 + 3 + 3`)

| Anggota | Fitur | File terkait | Tes yang dibuat |
|---|---|---|---|
| **Pancar** | **#1** Autentikasi, Sesi Multi-Role & *Role-Based Guard*<br>**#10** Admin Monitoring & Manajemen Master Data | `lib/data/local/app_database.dart`, `lib/data/local/seeder.dart`, `lib/core/router/app_router.dart`, `lib/providers.dart`, `lib/domain/models/monitoring_stats.dart`, `lib/data/repositories/user_repository_impl.dart`, `lib/data/repositories/ticket_repository_impl.dart` | `test/app_router_guard_test.dart`, `test/pancar_repositories_test.dart` |
| **Alzeena** | **#2** Feed Aduan Publik Adaptif (HP / Tablet / Desktop)<br>**#9** Profil, Statistik Pengguna, Aduan Saya & Bantuan | `lib/core/theme/` (`app_colors.dart`, `app_typography.dart`, `app_shapes.dart`, `app_theme.dart`), `lib/core/widgets/` (`adaptive_scaffold.dart`, `app_top_bar.dart`, `app_bottom_nav_bar.dart`, `ticket_card.dart`, `most_liked_button.dart`, `status_badge.dart`, `profile_cards.dart`, `help_dialogs.dart`, `state_views.dart`), UI `lib/features/ticket_detail/ticket_detail_screen.dart` | `test/campus_glass_widgets_test.dart` |
| **Satria** | **#3** Pencarian & Filter Dinamis (Status, Kategori, Sort)<br>**#4** Urgensi Publik (*Most Liked* — *"Saya Juga Mengalami"*)<br>**#5** Pengelompokan Otomatis Tiket **`✓ Selesai`** di Bawah | `lib/domain/models/`, `lib/domain/repositories/`, `lib/features/feed/` (`feed_screen.dart`, `feed_notifier.dart`, `feed_filter_notifier.dart`, `filter_drawer.dart`), `lib/data/repositories/comment_repository_impl.dart`, `lib/features/ticket_detail/comment_notifier.dart` | `test/drift_repository_test.dart`, `test/feed_notifier_test.dart`, `test/ticket_status_and_filter_test.dart`, `test/widget_test.dart` |
| **Syafa** | **#6** Pengajuan & Edit Aduan (+1 Foto Lokal ≤5 MB)<br>**#7** Linear Auto-Claim & Alur Status Agen<br>**#8** Detail Tiket, Riwayat Status & Thread Komentar | `lib/features/auth/`, `lib/features/create_ticket/`, `lib/features/profile/`, `lib/features/admin/`, `lib/data/preferences/session_manager.dart`, `lib/core/utils/file_helper.dart`, `lib/core/utils/validators.dart` | `test/auth_and_session_test.dart`, `test/create_edit_ticket_and_photo_test.dart`, `test/profile_claim_and_admin_test.dart` |

> *Catatan transparansi:* Tabel di atas mengelompokkan **fokus pemaparan presentasi** menjadi `2 + 2 + 3 + 3` fitur tanpa tumpang tindih agar setiap anggota membahas 2–3 fitur utuh. Selama implementasi di Git, tetap ada kolaborasi lintas layer (*data/repository ↔ UI*), misalnya UI Auth/Admin ikut dibangun Syafa dan *polling* komentar ikut dibangun Satria.

## Yang sudah disediakan (Fondasi bersama)

- Skema **Drift SQLite** (6 tabel berelasi Foreign Key + index) di `lib/data/local/app_database.dart` beserta `app_database.g.dart`.
- **Database Seeder** (5 akun demo: Pelapor, Agen, Admin; 3 kategori aktif + 1 arsip; 30 tiket sampel lengkap dengan riwayat status, dukungan, & komentar).
- Konstanta bersama (`Role`, `TicketStatus`), tema ***Campus Glass*** (`lib/core/theme/`), dan global Riverpod providers (`lib/providers.dart`).
- Konfigurasi **9 rute `GoRouter`** dengan *Role-Based Redirect Guard* (`lib/core/router/app_router.dart`).

## Aturan agar tidak saling menunggu dan tidak bentrok

1. Widget tidak mengakses database Drift secara langsung. Alurnya: **Widget → Riverpod Notifier → Repository → Drift DAO / SharedPreferences**.
2. Proyek bersifat **Offline-First / Standalone**: jangan menambahkan backend eksternal, REST API (`http`/`dio`), atau Firebase/FCM.
3. Tidak ada kolom prioritas manual (`LOW`/`MEDIUM`/`HIGH`); urgensi ditentukan otomatis dari jumlah dukungan **Most Liked** (`ticket_supports`).
4. Tidak ada *assignment* manual oleh Admin; Agen melakukan **self-claim** mandiri pada tiket berstatus `BARU`.
5. Lampiran dibatasi maksimal **1 foto** (JPG/PNG, ≤5 MB) yang disimpan di direktori internal aplikasi (`path_provider`).
6. Tiket berstatus `SELESAI` / `DITUTUP` **wajib selalu dikelompokkan di blok paling bawah feed** dengan badge **`✓ Selesai`**.
7. Bahasa kode (class, variabel, file, commit) menggunakan **Bahasa Inggris**; seluruh teks UI & feedback (`SnackBar`) menggunakan **Bahasa Indonesia**.

## Kontrak antar fitur

| Dipakai oleh | Yang dipakai |
|---|---|
| **Satria** | `AppDatabase`, `ticketRepositoryProvider`, `commentRepositoryProvider`, `TicketCard`, `MostLikedButton`, `StatusBadge` |
| **Syafa** | `userRepositoryProvider` (`login`, `registerPelapor`, `createUserByAdmin`, `setUserActive`), `ticketRepositoryProvider` (`createTicket`, `updateTicket`, `softDeleteTicket`, `getMonitoringStats`, `getUserTicketStats`), `appRouterProvider`, `ProfileCards` |
| **Alzeena** | `Role`, `TicketStatus`, `SessionState` (`lib/providers.dart`) |
| **Pancar** | `SessionManager` (`isLoggedIn`, `role`), `FeedScreen`, `TicketDetailScreen`, serta integrasi rute layar milik Syafa |

Rute detail tiket menerima parameter ID: `context.push(AppRoutes.ticketDetailPath(ticketId))` → `/ticket/:id`.

## Git

- Branch kerja: `drift_database` (Pancar), `alzeena` (Alzeena), `syafa` (Syafa), terintegrasi ke **`main`**.
- Selalu jalankan `flutter analyze` dan `flutter test` sebelum menggabungkan branch ke `main`.

## Urutan demo presentasi (End-to-End)

1. **Pancar** — Fondasi data Drift (6 tabel), **`GoRouter` Role Guard** (#1), & query statistik Admin (#10).
2. **Syafa** — Demo **Login/Register → Buat Aduan + Foto (#6) → Auto-Claim & Status Agen (#7) → Detail & Komentar (#8) → Admin UI**.
3. **Satria** — Demo **Pencarian & Filter (#3) → Dukungan *Most Liked* (#4) → Blok `✓ Selesai` di Bawah (#5)**.
4. **Alzeena** — Demo **Design System *Campus Glass*, Feed Adaptif HP–Tablet (#2), Profil, `UserStatsCard`, & Dialog Bantuan (#9)**.
