import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:donezo/main.dart';
import 'package:donezo/models/journal_entry.dart';
import 'package:donezo/providers/checklist_provider.dart';
import 'package:donezo/providers/healing_provider.dart';
import 'package:donezo/providers/journal_provider.dart';
import 'package:donezo/providers/theme_provider.dart';
import 'package:donezo/screens/worry_journal_screen.dart';
import 'package:donezo/services/database_helper.dart';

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

  group('JournalEntry model serialization', () {
    test('round-trips cleanly through toMap, fromMap, and copyWith', () {
      final createdAt = DateTime(2026, 11, 28, 9, 30);
      final original = JournalEntry(
        id: 'journal_1',
        trigger: 'Left home quickly for work',
        worry: 'I might have left the stove burner on.',
        anxietyBefore: 8,
        anxietyAfter: 3,
        createdAt: createdAt,
      );

      final map = original.toMap();
      expect(map.containsKey('reframe'), isFalse);

      final restored = JournalEntry.fromMap(map);
      expect(restored, original);

      final updated = original.copyWith(anxietyAfter: 2);
      expect(updated.anxietyAfter, 2);
      expect(updated.trigger, original.trigger);
    });
  });

  group('JournalProvider SQLite persistence', () {
    test('adds, persists across restarts, and deletes journal entries',
        () async {
      final provider = JournalProvider();
      await provider.initialize();
      expect(provider.entries, isEmpty);

      provider.addEntry(
        trigger: 'Walking down the stairs',
        worry: 'What if the front door did not latch?',
        anxietyBefore: 8,
        anxietyAfter: 4,
      );
      await provider.pendingWrites;

      expect(provider.entries.length, 1);
      final savedId = provider.entries.first.id;

      // Simulate restart and confirm SQLite persistence.
      final restarted = JournalProvider();
      await restarted.initialize();
      expect(restarted.entries.length, 1);
      expect(restarted.entries.first.id, savedId);
      expect(restarted.entries.first.trigger, 'Walking down the stairs');
      expect(restarted.entries.first.anxietyBefore, 8);
      expect(restarted.entries.first.anxietyAfter, 4);

      // Delete entry and confirm deletion persists.
      restarted.deleteEntry(savedId);
      await restarted.pendingWrites;
      expect(restarted.entries, isEmpty);

      final afterDelete = JournalProvider();
      await afterDelete.initialize();
      expect(afterDelete.entries, isEmpty);
    });
  });

  group('WorryJournalScreen UI & simplified 4-step reflection flow', () {
    Future<MindSafeApp> buildApp() async {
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

      return MindSafeApp(
        themeProvider: themeProvider,
        checklistProvider: checklistProvider,
        healingProvider: healingProvider,
        journalProvider: journalProvider,
      );
    }

    testWidgets(
        'displays zero-pressure banner, exact 4-step field order without Reframe, Release Without Saving, and Save Entry',
        (WidgetTester tester) async {
      await tester.pumpWidget(await buildApp());
      await tester.pumpAndSettle();

      // Open Worry Journal from HomeScreen AppBar icon button.
      await tester.tap(find.byTooltip('Worry Journal'));
      await tester.pumpAndSettle();
      expect(find.byType(WorryJournalScreen), findsOneWidget);
      expect(find.text('Put Worries in Perspective'), findsOneWidget);

      // Open New Reflection form.
      await tester.tap(find.text('New Reflection'));
      await tester.pumpAndSettle();

      // Verify compassionate zero-pressure banner is visible and Reframe is removed.
      expect(
        find.text(
          "You don't have to save this entry—simply putting your worry into words helps you see it isn't as overwhelming as it feels. If you choose to save it, you can track your anxiety scores and spot patterns over time.",
        ),
        findsOneWidget,
      );
      expect(find.text('Realistic Reframe'), findsNothing);
      expect(find.text('What is the realistic truth?'), findsNothing);

      // Verify exact vertical order:
      // Anxiety Level Before -> Trigger -> Anxious Thought -> Anxiety Level After
      final beforeY =
          tester.getTopLeft(find.text('Anxiety Level Before')).dy;
      final triggerY = tester.getTopLeft(find.text('Trigger')).dy;
      final worryY = tester.getTopLeft(find.text('Anxious Thought')).dy;
      final afterY = tester.getTopLeft(find.text('Anxiety Level After')).dy;

      expect(beforeY, lessThan(triggerY));
      expect(triggerY, lessThan(worryY));
      expect(worryY, lessThan(afterY));

      // Enter text and choose "Release Without Saving" -> must NOT add an entry.
      await tester.enterText(
        find.widgetWithText(TextField, 'What triggered your anxiety?'),
        'Locked the car twice',
      );
      await tester.ensureVisible(find.text('Release Without Saving'));
      await tester.tap(find.text('Release Without Saving'));
      await tester.pumpAndSettle();

      expect(find.text('Put Worries in Perspective'), findsOneWidget);
      expect(find.text('Locked the car twice'), findsNothing);

      // Re-open New Reflection form and save a complete entry.
      await tester.tap(find.text('New Reflection'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'What triggered your anxiety?'),
        'Leaving for the office',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'What is the anxious thought?'),
        'Maybe I forgot to unplug the iron.',
      );

      await tester.ensureVisible(find.text('Save Entry'));
      await tester.tap(find.text('Save Entry'));
      await tester.pumpAndSettle();

      // Saved entry appears with default anxiety shift badge (6 → 3).
      expect(find.text('Leaving for the office'), findsOneWidget);
      expect(find.text('6 → 3'), findsOneWidget);
    });
  });
}
