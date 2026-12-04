import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tiketbantu_flutter/core/theme/app_theme.dart';
import 'package:tiketbantu_flutter/data/local/app_database.dart';
import 'package:tiketbantu_flutter/data/local/seeder.dart';
import 'package:tiketbantu_flutter/features/ticket_detail/comment_notifier.dart';
import 'package:tiketbantu_flutter/features/ticket_detail/ticket_detail_screen.dart';
import 'package:tiketbantu_flutter/providers.dart';

void main() {
  testWidgets(
      'Pelapor does not see Agent status control, and completed ticket locks comments',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'session_user_id': 2,
      'session_role': 'PELAPOR',
      'session_is_logged_in': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    await DatabaseSeeder.seedIfEmpty(db);

    // Ticket 4 is seeded with status SELESAI
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const TicketDetailScreen(ticketId: 4),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tindakan Agen'), findsNothing);
    expect(
      find.text('Aduan sudah selesai, komentar ditutup.'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => db.close());
  });

  testWidgets(
      'Agen sees status dropdown on DIPROSES ticket and polling timer stops on dispose',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'session_user_id': 4,
      'session_role': 'AGEN',
      'session_is_logged_in': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    await DatabaseSeeder.seedIfEmpty(db);

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appDatabaseProvider.overrideWithValue(db),
      ],
    );

    // Ticket 2 is seeded with status DIPROSES
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const TicketDetailScreen(ticketId: 2),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tindakan Agen'), findsOneWidget);
    expect(find.text('Ubah Status Penanganan'), findsOneWidget);

    final commentNotifier = container.read(commentProvider(2).notifier);
    expect(commentNotifier.hasActivePollingTimer, isTrue);

    // Unmount screen and dispose container -> timer must cancel cleanly
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    await tester.pump(const Duration(milliseconds: 50));
    expect(commentNotifier.hasActivePollingTimer, isFalse);
    await tester.runAsync(() => db.close());
  });
}
