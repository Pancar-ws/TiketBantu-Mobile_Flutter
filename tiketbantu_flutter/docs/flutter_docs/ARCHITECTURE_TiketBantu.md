# ARCHITECTURE.md — Arsitektur Sistem TiketBantu Mobile (Flutter)

**Adaptasi Arsitektur Sistem TiketBantu ke Flutter Cross-Platform (Offline-First / Standalone)**

Semua data dikelola secara lokal di perangkat menggunakan **Drift (SQLite)** untuk penyimpanan relasional utama dan **SharedPreferences** untuk penyimpanan sesi/preferensi pengguna. Tidak ada layanan backend atau REST API eksternal.

**Sumber Kebenaran (Source of Truth)**: `FEATURES_TiketBantu.md`, `APP_FLOW_TiketBantu.md`, & `Outline TiketBantu - 4 Anggota (Flutter).md`.

---

## 📐 High-Level Architecture (Flutter Standalone)

```mermaid
flowchart TB
    subgraph FlutterApp[Flutter App (Dart)]
        UI[Flutter M3 Widgets] --> Notifier[Riverpod Notifier / AsyncValue]
        Notifier --> Repo[Repository Interface & Impl]
        Repo --> DB[(Drift SQLite Database)]
        Repo --> SP[SharedPreferences (SessionManager)]
    end
```

Sistem terdiri dari komponen berikut:
1. **Flutter M3 UI** – Antarmuka adaptif menggunakan Material Design 3 (`ThemeData(useMaterial3: true)`).
2. **Riverpod + Unidirectional Data Flow (UDF)** – Widget mengirim aksi ke `Notifier`, yang memanggil `Repository` dan memancarkan state baru (`AsyncValue<T>` / `UiState<T>`).
3. **Drift (SQLite)** – *Single source of truth* reaktif untuk 5 entitas: `users`, `categories`, `tickets`, `ticket_supports`, dan `comments`.
4. **SharedPreferences (`SessionManager`)** – Menyimpan `userId`, `role`, token sesi lokal, dan status login.

---

## 🗄️ Skema Database Lokal (Drift / SQLite)

```dart
// 1. Tabel Users
class Users extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get email => text().unique()();
  TextColumn get nimNip => text().nullable()();
  TextColumn get passwordHash => text()();
  TextColumn get role => text()(); // PELAPOR | AGEN | ADMIN
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

// 2. Tabel Categories
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()(); // Teknologi & IT | Fasilitas Ruangan | Infrastruktur Umum
}

// 3. Tabel Tickets
class Tickets extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  IntColumn get categoryId => integer().references(Categories, #id)();
  TextColumn get locationBuilding => text()();
  TextColumn get locationFloor => text()();
  TextColumn get locationRoom => text()();
  TextColumn get status => text()(); // BARU | DIPROSES | SELESAI | DITUTUP
  TextColumn get imageUrl => text().nullable()(); // local file path
  IntColumn get reporterId => integer().references(Users, #id)();
  IntColumn get agentId => integer().nullable().references(Users, #id)(); // null until claimed
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()(); // null = aktif, non-null = soft-delete
}

// 4. Tabel TicketSupports (Composite Primary Key)
class TicketSupports extends Table {
  IntColumn get ticketId => integer().references(Tickets, #id)();
  IntColumn get userId => integer().references(Users, #id)();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {ticketId, userId};
}

// 5. Tabel Comments
class Comments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get ticketId => integer().references(Tickets, #id)();
  IntColumn get userId => integer().references(Users, #id)();
  TextColumn get content => text()();
  IntColumn get createdAt => integer()();
}
```

**Catatan**: Kolom `priority` tidak digunakan. Tingkat urgensi aduan dihitung otomatis dari jumlah dukungan pada tabel `ticket_supports`.

---

## 📱 Flutter App Architecture (MVVM + UDF)

```mermaid
flowchart LR
    UI -->|call method| Notifier
    Notifier -->|calls| Repo
    Repo -->|Drift DAO| DB
    Repo -->|SharedPrefs| SP
    DB -->|Stream| Repo
    SP -->|Future| Repo
    Repo -->|emit| Notifier
    Notifier -->|ref.watch| UI
```

### Layer Details
| Layer | Responsibility |
|---|---|
| **UI (Flutter Widgets)** | Menampilkan layar/komponen M3 secara deklaratif, mengirim event ke Notifier via `ref.read(...)`. |
| **Notifier (Riverpod)** | Menyimpan `AsyncValue<T>` / state fitur, memproses aksi user, memanggil Repository. |
| **Repository** | Abstraksi akses data, menggabungkan Drift DAO & `SessionManager`, menyediakan API `Stream`/`Future`. |
| **Drift DAO** | Operasi CRUD & query agregasi type-safe pada SQLite lokal. |
| **SharedPreferences** | Penyimpanan token sesi, `userId`, `role`, dan flag login. |

### Navigation (`GoRouter`)
- **Auth Routes**: `/login`, `/register` (hanya untuk role `PELAPOR`).
- **Main Shell Routes** (`AdaptiveScaffold` menyesuaikan navigasi berdasarkan `role`):
  - **Pelapor**: Feed, Buat Aduan, Profil (*Aduan Saya* dibuka dari Profil).
  - **Agen**: Feed, Profil (*Buat Aduan* tidak ditampilkan).
  - **Admin**: Feed, Buat Aduan, Monitoring, Profil.
- **Role Guard**: `GoRouter` `redirect` memeriksa status login dari `SessionManager` dan memblokir rute Admin bagi non-Admin.

---

## 🔐 Autentikasi & Otorisasi (Local)

1. Saat pendaftaran, data user disimpan ke tabel `users` dengan `role = 'PELAPOR'` secara default.
2. Login memverifikasi `email + passwordHash` pada tabel `users`.
3. `userId`, `role`, dan token sesi lokal disimpan ke `SharedPreferences` melalui `SessionManager`.
4. Setiap navigasi dan widget interaktif memeriksa `role` user aktif untuk menampilkan/menyembunyikan akses fitur.

---

## 📂 Penyimpanan Foto

- Foto dipilih melalui package `image_picker` (maksimal **1 foto**, format JPG/PNG, ukuran `<= 5 MB`).
- File disalin ke direktori dokumen internal aplikasi menggunakan `path_provider`:
  `{ApplicationDocumentsDirectory}/ticket_photos/{ticketId}.jpg`
- Path lokal disimpan ke kolom `imageUrl` pada tabel `tickets` dan ditampilkan menggunakan `Image.file(File(path))`.

---

## 📊 Fitur-Fitur Utama (Sesuai `FEATURES_TiketBantu.md`)
- **Feed Aduan** – `ListView.builder` dengan sorting `Most Liked` atau `Terbaru` serta *infinite scroll*.
- **Buat Aduan** – Form tervalidasi dengan lampiran 1 foto opsional.
- **Dukungan "Saya Juga Mengalami"** – Toggle pada tabel `ticket_supports`.
- **Klaim Tiket (Agen)** – Agen melakukan *self-claim* pada tiket berstatus `BARU` (*linear queue*).
- **Status Linear** – `BARU → DIPROSES → SELESAI / DITUTUP`.
- **Soft Delete (Trash)** – Admin dapat menandai tiket terhapus dengan mengisi `deletedAt`.
- **Monitoring (Admin)** – Statistik agregat dihitung langsung dari query `COUNT`/`GROUP BY` di Drift.

---

## 🚀 Deployment / Build
- Proyek dibangun menggunakan **Flutter SDK** (`flutter pub get`).
- Jalankan di emulator/device dengan `flutter run`, atau build rilis Android dengan `flutter build apk --release` / `flutter build appbundle`.
- Tidak ada server atau layanan cloud eksternal yang diperlukan.

---

## 📈 Batasan & Penyederhanaan
| Aspek | Keputusan Arsitektur |
|---|---|
| **Penyimpanan Lampiran** | 1 kolom `imageUrl` (path file lokal), tanpa cloud storage. |
| **Notifikasi** | `SnackBar` / Toast lokal, tanpa push notification (FCM) atau email. |
| **Realtime Updates** | Reactive `Stream` dari Drift + `Timer.periodic` 5 detik pada thread komentar. |
| **Assignment Agen** | Self-claim oleh Agen, tanpa penugasan manual Admin. |
| **Identitas** | Otentikasi lokal SQLite + `SharedPreferences`, tanpa OAuth/provider eksternal. |
