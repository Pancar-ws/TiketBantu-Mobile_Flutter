# APP_FLOW.md — Alur Aplikasi TiketBantu (Flutter — Offline-First)

> **Stack**: Flutter (Dart) + Material Design 3. State Management menggunakan **Riverpod**, navigasi **GoRouter**, persistensi lokal menggunakan **Drift (SQLite)** dan **SharedPreferences**. Tanpa backend eksternal.

---

## 📐 Sitemap Overview

```mermaid
graph TD
    A["🔐 Login / Register"] --> B["📊 Dashboard / Feed"]
    B --> C["🎫 Aduan"]
    B --> D["📈 Monitoring (Admin)"]
    B --> E["👤 Profil & Aduan Saya"]

    C --> C1["Feed Aduan Publik (Adaptif 1/2 Kolom)"]
    C --> C2["Buat Aduan Baru"]
    C --> C3["Detail Aduan"]

    C3 --> C3a["Riwayat Penanganan"]
    C3 --> C3b["Thread Komentar"]
    C3 --> C3c["Foto Bukti (1 Foto)"]
    C3 --> C3d["Dukungan Most Liked"]

    D --> D1["Monitoring Total & Status"]
    D --> D2["Statistik Per Kategori & Lokasi"]
    D --> D3["Manajemen Akun & Kategori"]

    E --> E1["Profil Saya & Stats"]
    E --> E2["Aduan Saya / Tiket Saya"]
```

---

## 🗂️ Route Structure (GoRouter — Role-Based Guard)

```dart
// Auth Routes
'/login'             -> LoginScreen (User / Agen / Admin)
'/register'          -> RegisterScreen (Pendaftaran pelapor, role default = PELAPOR)

// Main Shell Routes (Adaptive Scaffold: BottomNav / Rail / Drawer)
'/feed'              -> FeedScreen (Feed aduan publik; default Agen: sort = most_liked)
'/create-ticket'     -> CreateTicketScreen (Form buat aduan baru + 1 foto opsional)
'/ticket/:id'        -> TicketDetailScreen (Detail aduan read-only + komentar + lampiran)
'/my-tickets'        -> MyTicketsScreen (Aduan Saya — diakses melalui layar Profil)
'/profile'           -> ProfileScreen (Profil, UserStatsCard, QuickShortcuts, & Logout)

// Admin Routes (Protected by GoRouter Role Guard)
'/monitoring'        -> MonitoringScreen (Pure Monitoring Dashboard — Admin only)
'/user-management'   -> UserManagementScreen (Manajemen akun & kategori — Admin only)
```

---

## 🔐 Alur 1: Login, Register & Session (Auth)

```mermaid
flowchart TD
    Start["Buka Aplikasi"] --> CheckToken{"Sesi valid? (SharedPreferences)"}
    CheckToken -- Yes --> Feed["/feed"]
    CheckToken -- No --> LoginScreen["/login"]
    LoginScreen --> LoginSuccess["Simpan userId, role & token ke SharedPreferences"] --> Feed
    RegisterScreen --> RegisterSuccess["Auto-redirect ke /login"]
```

* Login & Register berupa form lokal; validasi kredensial dilakukan terhadap tabel `users` di **Drift (SQLite)** dan sesi disimpan di **SharedPreferences** (`SessionManager`).
* `GoRouter` `redirect` guard memastikan pengguna yang belum login diarahkan ke `/login` dan hanya role `ADMIN` yang bisa mengakses `/monitoring` serta `/user-management`.

---

## 📊 Alur 2: Dashboard / Feed (Layout Adaptif)

- Pada layar **Compact (`< 600px`)**: Single-column `ListView.builder` untuk Feed Aduan Publik, sedangkan Search, Filter, dan Sort diakses melalui `AppTopBar` / `Drawer` / `ModalBottomSheet`.
- Pada layar **Medium (`600px–839px`)** & **Expanded (`>= 840px`)**: Layout 2 kolom — kolom kiri berisi Feed Aduan Publik (`ListView.builder` + *infinite scroll*), kolom kanan berisi Search Bar, Filter Status/Kategori, Sort (*Most Liked* / *Terbaru*), dan ringkasan statistik.
- Default sorting berdasarkan role:
  - **Pelapor (User)**: Terbaru
  - **Agen**: Most Liked
  - **Admin**: Akses penuh Feed + tab Monitoring
- Tiket berstatus `SELESAI` / `DITUTUP` selalu dikelompokkan di blok paling bawah feed dengan badge `✓ Selesai`.

---

## 🎫 Alur 3: Buat Aduan Baru

1. User mengetuk **"➕ Buat Aduan"** (tab BottomNav atau *Quick Shortcut* di Profil).
2. Form berisi Judul, Kategori, Lokasi (Gedung, Lantai, Ruangan), Deskripsi, dan **opsional 1 foto** (JPG/PNG `<= 5 MB`) via `image_picker`.
3. Saat disubmit, foto disalin ke `getApplicationDocumentsDirectory()/ticket_photos/{ticketId}.jpg` dan data tiket disimpan ke **Drift** DAO.
4. `ScaffoldMessenger` menampilkan `SnackBar` **"Aduan berhasil dibuat"** dan `GoRouter` mengarahkan user ke `/ticket/:id`.

---

## 🖐️ Alur 4: Claim Tugas oleh Agen (Linear Queue)

1. Agen membuka Feed (default sort *Most Liked*).
2. Memilih aduan berstatus **BARU** dan mengetuk **"Klaim Aduan Ini"**, lalu mengonfirmasi di `AlertDialog`.
3. Update lokal di Drift pada baris tiket: `agentId = currentAgentId`, `status = DIPROSES`.
4. UI otomatis memperbarui badge kartu menjadi **🟡 Diproses** dan menampilkan `SnackBar` konfirmasi klaim.

> Tidak ada penugasan manual oleh Admin; Agen mengambil tiket secara mandiri (*First-Come-First-Served*).

---

## 🔄 Alur 5: Pembaruan Status Penanganan

- Pada `TicketDetailScreen`, Agen atau Admin dapat mengubah status melalui dropdown (`BARU` → `DIPROSES` → `SELESAI` / `DITUTUP`).
- Pembaruan disimpan ke **Drift**; UI memperbarui badge status secara reaktif via `Stream` dan memindahkan tiket `SELESAI`/`DITUTUP` ke blok bawah feed.

---

## ❤️ Alur 6: Dukungan "Saya Juga Mengalami" (Most Liked)

- User mengetuk tombol/ikon dukungan pada `TicketCard` atau `TicketDetailScreen`.
- Query toggle menambah/menghapus baris pada tabel `ticket_supports` di **Drift** (`UNIQUE(ticket_id, user_id)`).
- Counter jumlah dukungan ter-update instan dan posisi tiket naik pada sorting **Most Liked**.

---

## 💬 Alur 7: Thread Komentar (Polling Lokal / Reactive Stream)

- Komentar disimpan di tabel `comments` pada **Drift**.
- `DetailNotifier` mendengarkan `Stream` dari Drift DAO serta menjalankan `Timer.periodic(const Duration(seconds: 5), ...)` untuk menyinkronkan pembaruan komentar & counter dukungan secara otomatis tanpa *refresh* manual.

---

## 🔍 Alur 8: Search, Filter & Infinite Scroll

- Pencarian kata kunci (judul/deskripsi) dan filter (status, kategori, *Most Liked*) dieksekusi langsung melalui query **Drift** lokal.
- Pagination ditangani menggunakan `ScrollController` pada `ListView.builder` untuk memuat halaman berikutnya saat mendekati bagian bawah daftar.

---

## 📈 Alur 9: Monitoring Admin (Pure Monitoring)

- Admin melihat statistik agregat (total aduan, jumlah per status, dan distribusi per kategori/lokasi) yang dihitung dari query agregasi **Drift**.
- Tidak ada fitur penugasan agen manual; Admin fokus pada monitoring, manajemen akun/kategori, serta *soft delete* (`deletedAt`).

---

## 🍞 Alur 10: Feedback UI (Snackbar / Toast)

- Seluruh aksi pengguna (login, buat aduan, klaim tiket, ubah status, dukungan, komentar) memberikan umpan balik langsung melalui Material 3 `SnackBar` (`ScaffoldMessenger`).
- Tidak menggunakan push notification (FCM) atau notifikasi email.

---

## 🗄️ Arsitektur & State Management (MVVM + Riverpod UDF)

```mermaid
stateDiagram-v2
    [*] --> UI
    UI --> Notifier : User Action / Event
    Notifier --> Repository : Method Call
    Repository --> DriftDB : CRUD / SQL Query
    Repository --> SharedPrefs : Session Token & Role
    DriftDB --> Repository : Stream / Future
    Notifier --> UI : AsyncValue / UiState
```

- **UI Layer (Flutter Widgets)** bersifat deklaratif dan *stateless* (`ConsumerWidget` / `ConsumerStatefulWidget`) yang me-render state dari Riverpod `Notifier`.
- **Notifier Layer (Riverpod)** mengelola `AsyncValue<T>` / `UiState<T>` dan memproses aksi pengguna.
- **Repository Layer** mengabstraksi akses ke **Drift Database** dan **SharedPreferences**.
- Tidak ada layer jaringan/API eksternal.
