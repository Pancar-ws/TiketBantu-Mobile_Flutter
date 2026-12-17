import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiketbantu_flutter/core/constants/role.dart';
import 'package:tiketbantu_flutter/core/constants/ticket_status.dart';
import 'package:tiketbantu_flutter/core/router/app_router.dart';
import 'package:tiketbantu_flutter/core/theme/app_theme.dart';
import 'package:tiketbantu_flutter/core/widgets/adaptive_scaffold.dart';
import 'package:tiketbantu_flutter/core/widgets/app_bottom_nav_bar.dart';
import 'package:tiketbantu_flutter/core/widgets/app_button.dart';
import 'package:tiketbantu_flutter/core/widgets/app_text_field.dart';
import 'package:tiketbantu_flutter/core/widgets/app_top_bar.dart';
import 'package:tiketbantu_flutter/core/widgets/filter_pill.dart';
import 'package:tiketbantu_flutter/core/widgets/help_dialogs.dart';
import 'package:tiketbantu_flutter/core/widgets/hero_summary_card.dart';
import 'package:tiketbantu_flutter/core/widgets/most_liked_button.dart';
import 'package:tiketbantu_flutter/core/widgets/profile_cards.dart';
import 'package:tiketbantu_flutter/core/widgets/status_badge.dart';
import 'package:tiketbantu_flutter/core/widgets/ticket_card.dart';
import 'package:tiketbantu_flutter/domain/models/ticket.dart';

Ticket _sampleTicket({
  int id = 1,
  TicketStatus status = TicketStatus.baru,
  int reporterId = 99,
  bool isSupported = false,
}) {
  final now = DateTime(2026, 12, 6, 12, 0);
  return Ticket(
    id: id,
    title: 'Proyektor Ruang Kuliah 204 Tidak Menyala Saat Perkuliahan',
    description:
        'Lampu indikator berkedip merah dan kabel HDMI tidak terdeteksi di meja dosen.',
    categoryId: 2,
    categoryName: 'Hardware',
    locationBuilding: 'Gedung Teknik',
    locationFloor: '2',
    locationRoom: 'R. 204',
    status: status,
    reporterId: reporterId,
    reporterName: 'Budi Santoso',
    supportCount: 14,
    isSupportedByMe: isSupported,
    commentCount: 3,
    createdAt: now.subtract(const Duration(hours: 2)),
    updatedAt: now,
  );
}

void main() {
  testWidgets('TicketCard renders Campus Glass stub without overflow at 360px',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var tappedSupport = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TicketCard(
                ticket: _sampleTicket(status: TicketStatus.selesai),
                currentUserId: 2,
                isAdmin: false,
                onTap: () {},
                onToggleSupport: () => tappedSupport = true,
              ),
              const SizedBox(height: 12),
              TicketCard(
                ticket: _sampleTicket(id: 2, status: TicketStatus.baru),
                currentUserId: 2,
                isAdmin: false,
                onTap: () {},
                onToggleSupport: () => tappedSupport = true,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('#TKT-0001'), findsOneWidget);
    expect(find.text('✓ Selesai'), findsOneWidget);
    expect(find.text('Baru'), findsOneWidget);
    expect(find.text('Hardware'), findsNWidgets(2));
    expect(find.text('Detail Aduan'), findsNWidgets(2));
    expect(find.text('14'), findsNWidgets(2));

    // Tap active ticket's MostLikedButton
    await tester.tap(find.byType(MostLikedButton).last);
    expect(tappedSupport, isTrue);

    // Ensure touch target is at least 48x48dp
    final buttonSize = tester.getSize(find.byType(MostLikedButton).last);
    expect(buttonSize.width, greaterThanOrEqualTo(48));
    expect(buttonSize.height, greaterThanOrEqualTo(48));
  });

  testWidgets('StatusBadge renders all 4 statuses with accessible text',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Wrap(
            children: [
              StatusBadge(status: TicketStatus.baru),
              StatusBadge(status: TicketStatus.diproses),
              StatusBadge(status: TicketStatus.selesai),
              StatusBadge(status: TicketStatus.ditutup),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Baru'), findsOneWidget);
    expect(find.text('Diproses'), findsOneWidget);
    expect(find.text('✓ Selesai'), findsOneWidget);
    expect(find.text('Ditutup'), findsOneWidget);
  });

  testWidgets('AdaptiveScaffold switches nav mechanism across M3 breakpoints',
      (tester) async {
    Future<void> pumpAtWidth(double width, Role role) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: AdaptiveScaffold(
            currentRoute: AppRoutes.feed,
            role: role,
            onNavigate: (_) {},
            body: const ResponsiveDashboardLayout(
              primary: Text('Feed Utama'),
              secondary: Text('Sidebar Filter'),
            ),
          ),
        ),
      );
    }

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Compact (<600dp): floating AppBottomNavBar
    await pumpAtWidth(390, Role.pelapor);
    expect(find.byType(AppBottomNavBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(NavigationDrawer), findsNothing);
    expect(find.text('Feed Utama'), findsOneWidget);

    // Medium (600-839dp): NavigationRail + 2-column dashboard (Admin: no '+')
    await pumpAtWidth(700, Role.admin);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(AppBottomNavBar), findsNothing);
    expect(find.text('Kelola'), findsOneWidget);
    expect(find.text('Statistik'), findsOneWidget);
    expect(find.text('Buat Aduan'), findsNothing);
    expect(find.text('Sidebar Filter'), findsOneWidget);

    // Expanded (>=840dp): permanent NavigationDrawer
    await pumpAtWidth(960, Role.agen);
    expect(find.byType(NavigationDrawer), findsOneWidget);
    expect(find.text('Buat Aduan'), findsNothing);
  });

  testWidgets('Profile cards, help dialogs, inputs, and buttons work cleanly',
      (tester) async {
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    var loggedOut = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          appBar: const AppTopBar(title: 'Profil Saya'),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const UserGreetingHeader(
                  userName: 'Alzeena Rency',
                  role: Role.pelapor,
                ),
                const SizedBox(height: 12),
                const HeroSummaryCard(
                  openCount: 12,
                  affectedCount: 48,
                  doneCount: 9,
                ),
                const SizedBox(height: 12),
                FilterPill(
                  label: 'Most Liked',
                  selected: true,
                  icon: Icons.local_fire_department_rounded,
                  onTap: () {},
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: emailCtrl,
                  label: 'Email',
                ),
                const SizedBox(height: 12),
                AppPasswordField(controller: passCtrl),
                const SizedBox(height: 12),
                GradientButton(
                  label: 'Publikasikan Aduan',
                  onPressed: () {},
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Simpan',
                  onPressed: () {},
                ),
                const SizedBox(height: 12),
                const UserStatsCard(
                  sentCount: 5,
                  supportedCount: 8,
                  completedCount: 3,
                ),
                const SizedBox(height: 12),
                QuickShortcutsCard(
                  role: Role.pelapor,
                  onMyTicketsTap: () {},
                  onSupportedTicketsTap: () {},
                  onCreateTicketTap: () {},
                ),
                const SizedBox(height: 12),
                const HelpAndInfoCard(),
                const SizedBox(height: 12),
                LogoutCard(onConfirmLogout: () => loggedOut = true),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Pantau Aduan'), findsOneWidget);
    expect(find.text('Akses Cepat'), findsOneWidget);
    expect(find.text('Bantuan & Informasi'), findsOneWidget);

    await tester.ensureVisible(find.text('Panduan Penggunaan'));
    await tester.tap(find.text('Panduan Penggunaan'));
    await tester.pumpAndSettle();
    expect(find.byType(GuideDialog), findsOneWidget);
    expect(find.text('Panduan TiketBantu'), findsOneWidget);
    await tester.tap(find.text('Mengerti'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Kontak Unit Sarpras'));
    await tester.tap(find.text('Kontak Unit Sarpras'));
    await tester.pumpAndSettle();
    expect(find.byType(ContactDialog), findsOneWidget);
    expect(find.text('sarpras@kampus.ac.id'), findsOneWidget);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Keluar Akun'));
    await tester.tap(find.text('Keluar Akun'));
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi Keluar'), findsOneWidget);
    await tester.tap(find.text('Ya, Keluar'));
    await tester.pumpAndSettle();
    expect(loggedOut, isTrue);

    emailCtrl.dispose();
    passCtrl.dispose();
  });
}
