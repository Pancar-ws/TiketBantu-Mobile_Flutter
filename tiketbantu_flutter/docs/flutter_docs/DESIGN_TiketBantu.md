# DESIGN.md — Spesifikasi UI/UX & Design System Material Design 3 "Campus Glass" (Flutter)

Dokumen ini merupakan **Spesifikasi UI/UX & Design System** berbasis **Material Design 3 (M3)** dengan gaya visual **"Campus Glass"** (selaras dengan redesign TiketBantu Mobile) dan **Flutter Adaptive Design Guidelines** dengan pendekatan **Mobile-First** untuk aplikasi **TiketBantu Mobile (Flutter)**.

**Sumber Kebenaran (Source of Truth)**: `FEATURES_TiketBantu.md`, `APP_FLOW_TiketBantu.md`, `ARCHITECTURE_TiketBantu.md`, dan `Outline TiketBantu - 4 Anggota (Flutter).md`.

---

## 🎨 1. DESIGN SYSTEM & DESIGN TOKENS

### Design Philosophy ("Campus Glass" M3 Adaptive)
Aplikasi dirancang dengan pendekatan **Mobile-First M3 Adaptive** (`ThemeData(useMaterial3: true)`):
* **Ringan, Modern & Fungsional**: Latar terang lembut (`#F5F6FB` dengan *top wash* halus), kartu putih bersih (`GlassCard`) ber-border tipis (`#E6E8F0`) dan *ambient shadow* ringan.
* **Identitas Visual Tiket**: Kartu aduan utama (`TicketCard`) menggunakan bentuk *ticket stub* (`TicketStubBorder`) dengan lekukan *notch* kiri–kanan dan garis sobekan putus-putus.
* **Kelipatan 4px / 8px Baseline Grid**: Seluruh *spacing*, *padding*, *margin*, dan ukuran komponen menggunakan ritme 4dp/8dp.
* **Feedback Instan**: Feedback visual langsung via `SnackBar` (`ScaffoldMessenger`) tanpa modul notifikasi eksternal.

### Design Tokens (Konstanta Flutter)

#### A. Spacing Scale (`lib/core/theme/app_spacing.dart`)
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

#### B. Shape & Corner Radius Scale (`lib/core/theme/app_shapes.dart`)
```dart
class AppRadius {
  static const double none       = 0.0;
  static const double extraSmall = 4.0;    // Tag / Chip small
  static const double small      = 8.0;    // Compact controls
  static const double medium     = 12.0;   // Compact containers, SnackBar
  static const double large      = 16.0;   // Photo preview, Modal sheet
  static const double input      = 16.0;   // Rounded TextField
  static const double card       = 20.0;   // GlassCard & TicketStub card
  static const double extraLarge = 28.0;   // Primary Pill Button
  static const double navBar     = 32.0;   // Floating White-Glass BottomNavBar
  static const double full       = 9999.0; // Pill buttons, Badges, Avatars
}
```

---

## 📱 2. MOBILE-FIRST & ADAPTIVE BREAKPOINTS (`LayoutBuilder`)

Layout dirancang memprioritaskan *smartphone* dan beradaptasi secara mulus tanpa *horizontal scrolling* menggunakan `AdaptiveScaffold` & `ResponsiveDashboardLayout` (`LayoutBuilder` + `MediaQuery.sizeOf(context).width`):

### Target Mobile Resolution Baselines
* **360px** (Compact Small)
* **375px** (Compact Standard)
* **390px** (Compact Large)
* **412px** (Compact Android Standard)
* **430px** (Compact Plus/Pro Max)

### Adaptive Window Size Classes (Material 3)
| Window Class | Viewport Width | Layout Presentation | Navigation Mechanism (Flutter) |
|---|---|---|---|
| **Compact** | `< 600dp` | Single-column, Full-width margin `16dp`, cards tersusun vertikal | Floating White-Glass `AppBottomNavBar` per Role + `AppTopBar` |
| **Medium** | `600dp – 839dp` | 2-column layout (`ResponsiveDashboardLayout`), fluid padding | `NavigationRail` (`80dp`) |
| **Expanded** | `>= 840dp` | 2-column dashboard (Feed/Detail Kiri + Filter/Komentar Kanan) | Permanent `NavigationDrawer` (`256dp`) + Top Header |

---

## 🎨 3. MATERIAL 3 COLOR SYSTEM — "CAMPUS GLASS" (`lib/core/theme/app_colors.dart`)

Menggunakan palet **Brand Indigo** & **Brand Cyan** dengan aksen **Brand Violet**, **Rose Support** untuk tombol *"Saya Juga Mengalami"*, serta **Emerald Green** untuk indikator aduan Selesai:

```dart
class AppColors {
  // Brand Tokens (Campus Glass)
  static const brandIndigo     = Color(0xFF3B3FE8); // Primary Indigo
  static const brandIndigoDark = Color(0xFF2E2BC7);
  static const brandIndigoSoft = Color(0xFFEEF0FF);
  static const brandCyan       = Color(0xFF22C3EE); // CTA Gradient End
  static const brandViolet     = Color(0xFF7C5CFA); // Active Filter Gradient

  // Primary Roles
  static const primary            = brandIndigo;
  static const onPrimary          = Color(0xFFFFFFFF);
  static const primaryContainer   = brandIndigoSoft;
  static const onPrimaryContainer = Color(0xFF1E1B6B);

  // Secondary Roles
  static const secondary            = brandCyan;
  static const onSecondary          = Color(0xFFFFFFFF);
  static const secondaryContainer   = Color(0xFFE0F7FD);
  static const onSecondaryContainer = Color(0xFF0E4F61);

  // Tertiary / Accent Roles
  static const tertiary            = Color(0xFF10B981); // Emerald Success
  static const onTertiary          = Color(0xFFFFFFFF);
  static const tertiaryContainer   = Color(0xFFD1FAE5);
  static const onTertiaryContainer = Color(0xFF064E3B);

  // Surface & Background Roles
  static const background        = Color(0xFFF5F6FB); // Campus Glass AppBg
  static const onBackground      = Color(0xFF0F172A);
  static const surface           = Color(0xFFFFFFFF); // CardWhite
  static const onSurface         = Color(0xFF0F172A);
  static const surfaceVariant    = Color(0xFFF1F3F9);
  static const onSurfaceVariant  = Color(0xFF475569);
  static const inkMuted          = Color(0xFF64748B);

  // Support / Most Liked (Rose Heart & Orange Urgency)
  static const supportRose          = Color(0xFFE11D48);
  static const supportRoseContainer = Color(0xFFFFF1F2);
  static const supportRoseBorder    = Color(0xFFFECDD3);
  static const supportRoseText      = Color(0xFFBE123C);
  static const supportOrange        = Color(0xFFF97316);

  // Status Badges Colors (Pastel Bg / Accessible Fg >= 4.5:1)
  static const statusBaru       = Color(0xFFB45309);
  static const statusBaruBg     = Color(0xFFFEF3C7);
  static const statusDiproses   = Color(0xFF6D28D9);
  static const statusDiprosesBg = Color(0xFFEDE9FE);
  static const statusSelesai    = Color(0xFF15803D);
  static const statusSelesaiBg  = Color(0xFFDCFCE7);
  static const statusDitutup    = Color(0xFF475569);
  static const statusDitutupBg  = Color(0xFFF1F5F9);

  // Outline & Semantic Roles
  static const hairline         = Color(0xFFE6E8F0);
  static const outline          = Color(0xFFD5D9E4);
  static const outlineVariant   = hairline;
  static const error            = Color(0xFFDC2626);
  static const onError          = Color(0xFFFFFFFF);
  static const errorContainer   = Color(0xFFFEE2E2);
  static const onErrorContainer = Color(0xFF7F1D1D);
}
```

---

## 🔤 4. TYPOGRAPHY HIERARCHY (M3 `AppTypography`)

Diimplementasikan di `lib/core/theme/app_typography.dart` (UI sans-serif + `monospace` untuk kode tiket `#TKT-0001`):

| M3 Role (`TextTheme`) | Size | Weight | Line Height | Usage |
|---|---|---|---|---|
| `displayLarge` | 36sp | Bold (700) | 1.2 | Main hero banner / statistic highlight |
| `displayMedium` | 28sp | Bold (700) | 1.25 | Section hero / Dashboard metric |
| `headlineLarge` | 24sp | Bold (700) | 1.3 | Page title / Greeting headline |
| `headlineMedium` | 20sp | Bold (700) | 1.35 | Section header / Detail title / Dialog title |
| `titleLarge` | 18sp | SemiBold (600) | 1.4 | Ticket card title |
| `titleMedium` | 16sp | SemiBold (600) | 1.4 | List item title / Subtitle |
| `bodyLarge` | 16sp | Regular (400) | 1.5 | Primary body text / Deskripsi aduan |
| `bodyMedium` | 14sp | Regular (400) | 1.5 | Standard body text / form inputs |
| `bodySmall` | 12sp | Regular (400) | 1.4 | Supporting text / Timestamp / Lokasi |
| `labelLarge` | 14sp | SemiBold (600) | 1.3 | Button text / FilterPill label |
| `labelMedium` | 12sp | SemiBold (600) | 1.3 | Chips / Most Liked Counter |
| `labelSmall` | 11sp | SemiBold (600) | 1.2 | Status Badges (`✓ Selesai`, `Baru`, `Diproses`) |
| `ticketCode` | 12.5sp | Bold (700) | — | Kode tiket monospace (`#TKT-0001`) |

---

## 🏛️ 5. APP STRUCTURE & NAVIGATION

### A. Top App Bar (`AppTopBar` & `UserGreetingHeader`)
* Tinggi standar: `64dp` (`AppTopBar`).
* Elemen:
  * Leading circular back button (`48x48dp` touch target).
  * Title & optional subtitle (misal: *"Detail Aduan"*, `#TKT-0001`).
  * Action Icons: maksimal 2 ikon (misal Search/Filter). *Tanpa ikon notifikasi*.
* `UserGreetingHeader`: wordmark **TiketBantu** (*"Layanan Sarpras Kampus"*), `InitialsAvatar`, dan sapaan dinamis per role.

### B. Floating White-Glass Bottom Navigation Bar (`AppBottomNavBar` — Compact)
* Kapsul putih semi-transparan (`AppRadius.navBar` = `32dp`) dengan tombol bulat `+` bergradien Indigo→Cyan untuk **Buat Aduan** (khusus `Pelapor` & `Admin`).
* Destinasi per Role (Sinkron dengan `APP_FLOW_TiketBantu.md` & `app_router.dart`):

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

## 🧩 6. SPESIFIKASI KOMPONEN KHUSUS TIKETBANTU ("CAMPUS GLASS")

### A. Card Feed Aduan (`TicketCard` — `TicketStubBorder`)
* **Bentuk**: Kartu putih beradius `20dp` dengan lekukan *notch* setengah lingkaran di sisi kiri & kanan + garis sobekan putus-putus (`_DottedTearLine`) pemisah footer.
* **Header**: Kode tiket `#TKT-0001` (`AppTypography.ticketCode`) + waktu relatif + `StatusBadge`.
* **Reporter & Content**: `InitialsAvatar` (palet warna deterministik) + Nama + Judul (`titleLarge`) + Deskripsi Singkat (max 2 baris, `TextOverflow.ellipsis`).
* **Category & Location Pills**: `CategoryBadge` (warna & ikon unik untuk *Jaringan*, *Hardware*, *Software*, *Fasilitas*, *Umum*) + `TagChip` lokasi (soft cyan).
* **Media Preview**: **1 Foto Opsional** (`AspectRatio` 16:9, radius `16dp`) dengan overlay pill *"Foto Bukti Lapangan"*.
* **Footer**: `MostLikedButton` (gaya `SupportPill` hati ♥ rose dengan animasi scale, min `48x48dp`) + Counter Komentar.
* **StatusBadge Colors (Pastel + Accessible Contrast >= 4.5:1)**:
  * **BARU**: Amber Pastel (`#FEF3C7` / `#B45309`).
  * **DIPROSES**: Violet Pastel (`#EDE9FE` / `#6D28D9`).
  * **SELESAI**: Emerald Pastel dengan Ikon Centang (`✓ Selesai`, `#DCFCE7` / `#15803D`).
  * **DITUTUP**: Slate Pastel (`#F1F5F9` / `#475569`).

### B. Komponen Tambahan Terintegrasi (`lib/core/widgets/`)
* **`AppBackground` & `GlassCard`**: Latar belakang *soft wash* dan kartu putih ber-border tipis.
* **`AppButton`, `AppOutlinedButton`, `GradientButton`**: Tombol pill (`minHeight: 48dp`), termasuk CTA gradien Indigo→Cyan.
* **`AppTextField`, `AppPasswordField`, `AppSearchField`**: Input rounded `16dp` dengan validasi inline & toggle password.
* **`HeroSummaryCard` & `FilterPill`**: Ringkasan *"Pantau Aduan"* bergradien pastel & filter pill gradien Indigo→Violet saat aktif.
* **`UserStatsCard`**: Menampilkan 3 statistik utama user (*Aduan Saya / Tugas*, *Didukung*, *Selesai*).
* **`QuickShortcutsCard`**: Shortcut cepat (*Aduan Saya / Tugas Saya*, *Aduan Saya Dukung*, *Buat Aduan Baru*).
* **`HelpAndInfoCard` + `GuideDialog` & `ContactDialog`**: Panduan penggunaan & kontak unit sarpras.
* **`LogoutCard`**: Tombol logout dengan `AlertDialog` konfirmasi.

### C. Feedback UI (`SnackBar` M3)
* Gunakan `ScaffoldMessenger.of(context).showSnackBar(...)` untuk konfirmasi aksi (*"Aduan berhasil dibuat"*, *"Status diperbarui."*, *"Aduan berhasil diklaim."*) dan pesan error validasi.

---

## 👆 7. TOUCH, FORMS & ACCESSIBILITY

1. **Touch Target**: Minimal `48dp × 48dp` (`constraints: BoxConstraints(minWidth: 48, minHeight: 48)`) untuk semua elemen interaktif.
2. **Form Buat Aduan**: Single-column layout di dalam `SingleChildScrollView` agar aman saat keyboard virtual muncul; field wajib (*Judul*, *Kategori*, *Lokasi Gedung/Lantai/Ruangan*, *Deskripsi*) + *Photo Picker Box* (maks 1 foto JPG/PNG ≤ 5MB).
3. **Accessibility**: Menggunakan `Icons` / Material Symbols standar, kontras minimal `4.5:1` (WCAG AA), dan status selalu disertai teks + ikon (`✓ Selesai`, bukan warna saja).
4. **Loading, Empty, Error States**: Setiap layar menyediakan `SkeletonLoading`, `EmptyState`, dan `ErrorState` yang *actionable* (tombol *Coba Lagi*).
