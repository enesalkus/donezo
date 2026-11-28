import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:donezo/debug/admin_debug_panel.dart';
import 'package:donezo/main.dart';
import 'package:donezo/providers/checklist_provider.dart';
import 'package:donezo/providers/healing_provider.dart';
import 'package:donezo/providers/journal_provider.dart';
import 'package:donezo/providers/theme_provider.dart';
import 'package:donezo/services/database_helper.dart';
import 'package:donezo/widgets/sos_button.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseHelper.instance.resetForTesting();
  });

  tearDown(() async {
    await DatabaseHelper.instance.close();
  });

  group('AdminDebugPanel smart past-date finder', () {
    test('selects yesterday when yesterday is empty', () {
      final today = DateTime(2026, 11, 28, 15, 0);
      final result = AdminDebugPanel.findNearestEmptyPastDate(
        occupiedDates: const <String>{},
        beforeDate: today,
      );

      expect(result, DateTime(2026, 11, 27));
    });

    test('skips occupied dates and selects nearest empty past date', () {
      final today = DateTime(2026, 11, 28, 15, 0);
      final result = AdminDebugPanel.findNearestEmptyPastDate(
        occupiedDates: const <String>{'2026-11-27', '2026-11-26'},
        beforeDate: today,
      );

      expect(result, DateTime(2026, 11, 25));

      // Stepping backward again skips already occupied earlier dates too.
      final stepped = AdminDebugPanel.findNearestEmptyPastDate(
        occupiedDates: const <String>{'2026-11-27', '2026-11-26', '2026-11-24'},
        beforeDate: result,
      );
      expect(stepped, DateTime(2026, 11, 23));
    });
  });

  group('SosButton long-press & AdminDebugPanel data injection', () {
    testWidgets('SosButton supports both normal tap and optional onLongPress',
        (WidgetTester tester) async {
      var tapCount = 0;
      var longPressCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SosButton(
                onPressed: () => tapCount++,
                onLongPress: () => longPressCount++,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(SosButton));
      await tester.pump();
      expect(tapCount, 1);
      expect(longPressCount, 0);

      await tester.longPress(find.byType(SosButton));
      await tester.pumpAndSettle();
      expect(tapCount, 1);
      expect(longPressCount, 1);
    });

    testWidgets(
        'long-pressing HomeScreen SosButton opens AdminDebugPanel and injects past-date journal entry',
        (WidgetTester tester) async {
      final themeProvider = ThemeProvider();
      final checklistProvider = ChecklistProvider();
      final healingProvider = HealingProvider();
      final journalProvider = JournalProvider();

      await Future.wait([
        themeProvider.initialize(),
        checklistProvider.initialize(),
        healingProvider.initialize(),
        journalProvider.initialize(),
      ]);

      await tester.pumpWidget(
        MindSafeApp(
          themeProvider: themeProvider,
          checklistProvider: checklistProvider,
          healingProvider: healingProvider,
          journalProvider: journalProvider,
        ),
      );
      await tester.pumpAndSettle();

      // Long-press the home SosButton to open hidden Admin Debug Panel.
      await tester.longPress(find.byType(SosButton));
      await tester.pumpAndSettle();

      expect(find.text('Admin Debug Panel'), findsOneWidget);

      final expectedYesterday = AdminDebugPanel.findNearestEmptyPastDate(
        occupiedDates: const <String>{},
      );
      final expectedDateText =
          AdminDebugPanel.formatCalendarDate(expectedYesterday);
      expect(find.text(expectedDateText), findsOneWidget);

      // Inject journal entry for that past date.
      await tester.ensureVisible(find.text('Add Journal Entry'));
      await tester.tap(find.text('Add Journal Entry'));
      await tester.pumpAndSettle();
      await journalProvider.pendingWrites;

      expect(journalProvider.entries.length, 1);
      final savedEntry = journalProvider.entries.first;
      expect(
        AdminDebugPanel.formatCalendarDate(savedEntry.createdAt),
        expectedDateText,
      );
      expect(savedEntry.anxietyBefore, 8);
      expect(savedEntry.anxietyAfter, 4);

      // Verify persistence across a fresh provider reload.
      final restartedJournal = JournalProvider();
      await restartedJournal.initialize();
      expect(restartedJournal.entries.length, 1);
      expect(
        AdminDebugPanel.formatCalendarDate(
          restartedJournal.entries.first.createdAt,
        ),
        expectedDateText,
      );
    });
  });
}
