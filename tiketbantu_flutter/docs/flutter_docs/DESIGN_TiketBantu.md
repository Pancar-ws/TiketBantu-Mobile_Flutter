# DESIGN.md — Spesifikasi UI/UX & Design System Material Design 3 (Flutter)

Dokumen ini merupakan **Spesifikasi UI/UX & Design System** berbasis **Material Design 3 (M3)** dan **Flutter Adaptive Design Guidelines** dengan pendekatan **Mobile-First** untuk aplikasi **TiketBantu Mobile (Flutter)**.

**Sumber Kebenaran (Source of Truth)**: `FEATURES_TiketBantu.md`, `APP_FLOW_TiketBantu.md`, `ARCHITECTURE_TiketBantu.md`, dan `Outline TiketBantu - 4 Anggota (Flutter).md`.

---

## 🎨 1. DESIGN SYSTEM & DESIGN TOKENS

### Design Philosophy
Aplikasi dirancang dengan pendekatan **Mobile-First M3 Adaptive** (`ThemeData(useMaterial3: true)`):
* **Minimalis, Fungsional, & Terstruktur**: Bebas dari dekorasi berlebihan; setiap elemen memiliki fungsi UX yang jelas.
* **Kelipatan 4px / 8px Baseline Grid**: Seluruh *spacing*, *padding*, *margin*, dan ukuran komponen menggunakan ritme 4dp/8dp.
* **Elevation & Surface Controlled**: Penggunaan `surfaceContainer` dan *tonal elevation* M3 untuk hierarki visual tanpa *shadow* berat.
* **Feedback Instan**: Feedback visual langsung via `SnackBar` (`ScaffoldMessenger`) tanpa modul notifikasi eksternal.

### Design Tokens (Konstanta Flutter)

#### A. Spacing Scale (`app_spacing.dart`)
```dart
class AppSpacing {
  static const double xs   = 4.0;   // Tight gap / icon padding
  static const double sm   = 8.0;   // Inner element gap
  static const double md   = 12.0;  // Compact padding
  static const double base = 16.0;  // Mobile horizontal baseline margin
  static const double lg   = 20.0;  // Card inner padding
  static const double xl   = 24.0;  // Section spacing
  static const double xxl  = 32.0;  // Container gap
  static const double xxxl = 48.0;  // Large section gap
}
```

#### B. Shape & Corner Radius Scale (`app_shapes.dart`)
```dart
class AppRadius {
  static const double none       = 0.0;
  static const double extraSmall = 4.0;    // Tag / Chip small
  static const double small      = 8.0;    // Button, TextField
  static const double medium     = 12.0;   // Cards, Compact Dialog
  static const double large      = 16.0;   // Large Cards, BottomSheet
  static const double extraLarge = 28.0;   // FAB, Navigation Rail Item
  static const double full       = 9999.0; // Pill buttons, Badges, Avatars
}
```

---

## 📱 2. MOBILE-FIRST & ADAPTIVE BREAKPOINTS (`LayoutBuilder`)

Layout dirancang memprioritaskan *smartphone* dan beradaptasi secara mulus tanpa *horizontal scrolling* menggunakan `LayoutBuilder` / `MediaQuery.sizeOf(context).width`:

### Target Mobile Resolution Baselines
* **360px** (Compact Small)
* **375px** (Compact Standard)
* **390px** (Compact Large)
* **412px** (Compact Android Standard)
* **430px** (Compact Plus/Pro Max)

### Adaptive Window Size Classes (Material 3)
| Window Class | Viewport Width | Layout Presentation | Navigation Mechanism (Flutter) |
|---|---|---|---|
| **Compact** | `< 600dp` | Single-column, Full-width margin `16dp`, cards tersusun vertikal | `NavigationBar` (Bottom Nav per Role) + `AppBar` |
| **Medium** | `600dp – 839dp` | 2-column grid, responsive card width, fluid padding | `NavigationRail` / `Drawer` |
| **Expanded** | `>= 840dp` | Multi-column, 2-column dashboard (Feed Kiri + Search/Filter/Stats Kanan) | Permanent `NavigationDrawer` + Top Header |

---

## 🎨 3. MATERIAL 3 COLOR SYSTEM & ROLES (`app_colors.dart`)

Menggunakan palet *Electric Cobalt* & *Vibrant Cyan*, serta *Emerald Green* untuk indikator aduan Selesai:

```dart
class AppColors {
  // Primary Roles
  static const primary            = Color(0xFF2563EB); // Electric Cobalt Blue
  static const onPrimary          = Color(0xFFFFFFFF);
  static const primaryContainer   = Color(0xFFDBEAFE);
  static const onPrimaryContainer = Color(0xFF1E3A8A);

  // Secondary Roles
  static const secondary            = Color(0xFF06B6D4); // Vibrant Cyan
  static const onSecondary          = Color(0xFFFFFFFF);
  static const secondaryContainer   = Color(0xFFCFFAFE);
  static const onSecondaryContainer = Color(0xFF164E63);

  // Tertiary / Accent Roles
  static const tertiary            = Color(0xFF10B981); // Emerald Mint / Success Green
  static const onTertiary          = Color(0xFFFFFFFF);
  static const tertiaryContainer   = Color(0xFFD1FAE5);
  static const onTertiaryContainer = Color(0xFF064E3B);

  // Surface & Background Roles
  static const background        = Color(0xFFF8FAFC);
  static const onBackground      = Color(0xFF0F172A);
  static const surface           = Color(0xFFFFFFFF);
  static const onSurface         = Color(0xFF0F172A);
  static const surfaceVariant    = Color(0xFFF1F5F9);
  static const onSurfaceVariant  = Color(0xFF475569);

  static const surfaceContainerLowest  = Color(0xFFFFFFFF);
  static const surfaceContainerLow     = Color(0xFFF8FAFC);
  static const surfaceContainer        = Color(0xFFF1F5F9);
  static const surfaceContainerHigh    = Color(0xFFE2E8F0);
  static const surfaceContainerHighest = Color(0xFFCBD5E1);

  // Status Badges Colors
  static const statusBaru     = Color(0xFF2563EB); // Primary Blue
  static const statusDiproses = Color(0xFFF59E0B); // Amber / Warning
  static const statusSelesai  = Color(0xFF10B981); // Emerald Green ✓
  static const statusDitutup  = Color(0xFF64748B); // Slate Gray

  // Outline & Semantic Roles
  static const outline        = Color(0xFFCBD5E1);
  static const outlineVariant = Color(0xFFE2E8F0);
  static const error          = Color(0xFFEF4444);
  static const onError        = Color(0xFFFFFFFF);
  static const errorContainer = Color(0xFFFEE2E2);
  static const onErrorContainer = Color(0xFF7F1D1D);
}
```

---

## 🔤 4. TYPOGRAPHY HIERARCHY (M3 `TextTheme`)

Font Utama: **Plus Jakarta Sans** / **Roboto** (UI) dan **JetBrains Mono** (ID Tiket & Kode).

| M3 Role (`TextTheme`) | Size | Weight | Line Height | Usage |
|---|---|---|---|---|
| `displayLarge` | 36sp | Bold (700) | 1.2 | Main hero banner / statistic highlight |
| `displayMedium` | 28sp | Bold (700) | 1.25 | Section hero / Dashboard metric |
| `headlineLarge` | 24sp | SemiBold (600) | 1.3 | Page title (e.g., Feed Aduan) |
| `headlineMedium` | 20sp | SemiBold (600) | 1.35 | Section header / Dialog title |
| `titleLarge` | 18sp | Medium (500) | 1.4 | Ticket card title |
| `titleMedium` | 16sp | Medium (500) | 1.4 | List item title / Subtitle |
| `bodyLarge` | 16sp | Regular (400) | 1.5 | Primary body text / Deskripsi aduan |
| `bodyMedium` | 14sp | Regular (400) | 1.5 | Standard body text / form inputs |
| `bodySmall` | 12sp | Regular (400) | 1.4 | Supporting text / Timestamp / Lokasi |
| `labelLarge` | 14sp | Medium (500) | 1.3 | Button text / Tab label |
| `labelMedium` | 12sp | Medium (500) | 1.3 | Chips / Navigation labels / Most Liked Counter |
| `labelSmall` | 11sp | Medium (500) | 1.2 | Status Badges (`✓ Selesai`, `Baru`, `Diproses`) |

---

## 🏛️ 5. APP STRUCTURE & NAVIGATION

### A. Top App Bar (`AppTopBar`)
* Tinggi standard: `56dp – 64dp`.
* Elemen:
  * Leading Icon (Menu / Back Button) dengan *touch target* minimal `48x48dp`.
  * Title (misal: *"Feed Aduan"*, *"Detail Aduan"*).
  * Action Icons: maksimal 2 ikon (**Search** 🔍 dan **Filter** ⚙️). *Tanpa ikon notifikasi*.

### B. Bottom Navigation Bar (`NavigationBar` — Compact)
* Tinggi: `80dp` (termasuk safe area).
* Destinasi per Role (Sinkron dengan `APP_FLOW_TiketBantu.md` & `ARCHITECTURE_TiketBantu.md`):

| Menu Item | User (Pelapor) | Agen (Petugas) | Admin | Deskripsi |
|---|:---:|:---:|:---:|---|
| 🏠 **Feed Aduan** | ✅ | ✅ | ✅ | Feed publik aduan (Most Liked / Terbaru) |
| ➕ **Buat Aduan** | ✅ | ❌ | ✅ | Form pengajuan aduan baru + 1 foto opsional |
| 📊 **Monitoring** | ❌ | ❌ | ✅ | Pure Monitoring dashboard statistik & User Management |
| 👤 **Profil** | ✅ | ✅ | ✅ | Profil, `UserStatsCard`, `QuickShortcutsCard` (*Aduan Saya*) |

* *Catatan Penting*: Menu **"Aduan Saya / Tiket Saya"** diakses melalui layar **Profil** (`QuickShortcutsCard`), bukan tab Bottom Navigation tersendiri.

### C. Navigation Rail / Drawer (Medium & Expanded)
* Pada layar `600dp–839dp`: `NavigationRail` (`80dp`).
* Pada layar `>= 840dp`: `NavigationDrawer` permanen (`256dp`) di sisi kiri.

---

## 🧩 6. SPESIFIKASI KOMPONEN KHUSUS TIKETBANTU

### A. Card Feed Aduan (`TicketCard`)
* **Header**: `InitialsAvatar` Pelapor + Nama + Timestamp + `StatusBadge`.
* **Content**: Judul Aduan (`titleLarge`) + Deskripsi Singkat (max 2 baris, `TextOverflow.ellipsis`).
* **Location Pill**: `TagChip` (Gedung + Lantai + Ruangan).
* **Media Preview**: **1 Foto Opsional** (`AspectRatio` 16:9 / 4:3, `BorderRadius.circular(8)`).
* **Footer**: `MostLikedButton` ("Saya Juga Mengalami") + Counter Dukungan + Counter Komentar.
* **StatusBadge Colors**:
  * **BARU**: Blue Pill (`#2563EB`).
  * **DIPROSES**: Amber Pill (`#F59E0B`).
  * **SELESAI**: Emerald Green Pill dengan Ikon Centang (`✓ Selesai`, `#10B981`).
  * **DITUTUP**: Slate Gray Pill (`#64748B`).

### B. Komponen Tambahan Terintegrasi (Profil & Bantuan)
* **`UserStatsCard`**: Menampilkan 3 statistik utama user (aduan terkirim, dukungan diberikan, aduan selesai).
* **`QuickShortcutsCard`**: 3 shortcut cepat (*Aduan Saya*, *Aduan Saya Dukung*, *Buat Aduan Baru*).
* **`HelpAndInfoCard` + `GuideDialog` & `ContactDialog`**: Panduan penggunaan & kontak unit sarpras.
* **`LogoutCard`**: Tombol logout dengan `AlertDialog` konfirmasi.

### C. Feedback UI (`SnackBar` M3)
* Gunakan `ScaffoldMessenger.of(context).showSnackBar(...)` untuk konfirmasi aksi (*"Aduan berhasil dibuat"*, *"Status berhasil diperbarui"*, *"Dukungan ditambahkan"*) dan pesan error validasi.

---

## 👆 7. TOUCH, FORMS & ACCESSIBILITY

1. **Touch Target**: Minimal `48dp × 48dp` (`constraints: BoxConstraints(minWidth: 48, minHeight: 48)`) untuk semua elemen interaktif.
2. **Form Buat Aduan**: Single-column layout di dalam `SingleChildScrollView` agar aman saat keyboard virtual muncul; field wajib (*Judul*, *Kategori*, *Lokasi Gedung/Lantai/Ruangan*, *Deskripsi*) + *Photo Picker Box* (maks 1 foto JPG/PNG ≤ 5MB).
3. **Accessibility**: Menggunakan `Icons` / Material Symbols standar, kontras minimal `4.5:1` (WCAG AA), dan status selalu disertai teks + ikon (bukan warna saja).
4. **Loading, Empty, Error States**: Setiap layar menyediakan `SkeletonLoading`, `EmptyState`, dan `ErrorState` yang *actionable* (tombol *Coba Lagi*).
