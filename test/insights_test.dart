import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:donezo/main.dart';
import 'package:donezo/providers/checklist_provider.dart';
import 'package:donezo/providers/healing_provider.dart';
import 'package:donezo/providers/journal_provider.dart';
import 'package:donezo/providers/theme_provider.dart';
import 'package:donezo/screens/insights_screen.dart';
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

  Future<MindSafeApp> buildApp({
    ChecklistProvider? checklistProvider,
    HealingProvider? healingProvider,
    JournalProvider? journalProvider,
  }) async {
    final theme = ThemeProvider();
    final checklist = checklistProvider ?? ChecklistProvider();
    final healing = healingProvider ?? HealingProvider();
    final journal = journalProvider ?? JournalProvider();

    await Future.wait([
      theme.initialize(),
      checklist.initialize(),
      healing.initialize(),
      journal.initialize(),
    ]);

    return MindSafeApp(
      themeProvider: theme,
      checklistProvider: checklist,
      healingProvider: healing,
      journalProvider: journal,
    );
  }

  testWidgets(
      'navigates from HomeScreen AppBar and displays empty states gracefully',
      (WidgetTester tester) async {
    final checklistProvider = ChecklistProvider();
    await checklistProvider.initialize();
    for (final item in checklistProvider.allItems.toList()) {
      checklistProvider.deleteTask(item.id);
    }
    await checklistProvider.pendingWrites;

    await tester.pumpWidget(
      await buildApp(checklistProvider: checklistProvider),
    );
    await tester.pumpAndSettle();

    // Navigate via HomeScreen AppBar Progress & Insights button.
    await tester.tap(find.byIcon(Icons.insights_outlined));
    await tester.pumpAndSettle();

    expect(find.byType(InsightsScreen), findsOneWidget);
    expect(find.text('Progress & Insights'), findsOneWidget);

    // Empty state for Daily Routine Summary.
    expect(find.textContaining('No daily tasks yet.'), findsOneWidget);

    // Inactive state for Healing Mode Progress.
    expect(find.textContaining('Healing Mode is currently inactive.'),
        findsOneWidget);

    // Empty state for CBT Worry Journal Analytics.
    expect(find.textContaining('No saved reflections yet.'), findsOneWidget);
  });

  testWidgets(
      'displays populated checklist percentage, Healing Mode reduction, and pure Flutter journal trend chart',
      (WidgetTester tester) async {
    final startDate = DateTime(2026, 11, 1, 9, 0);

    // 1. Checklist: complete 3 of 6 default daily tasks -> 50%.
    final checklistProvider = ChecklistProvider();
    await checklistProvider.initialize();
    checklistProvider.toggleTask('daily_1');
    checklistProvider.toggleTask('daily_2');
    checklistProvider.toggleTask('daily_3');
    await checklistProvider.pendingWrites;

    // 2. Healing Mode: start at 5/day (-1/week), advance 2 weeks -> Week 3, 3/day (40% reduction), 1 used today.
    final healingProvider = HealingProvider();
    await healingProvider.initialize(now: startDate);
    healingProvider.enableHealingMode(
      initialDailyQuota: 5,
      weeklyDecrement: 1,
      now: startDate,
    );
    final week3Date = startDate.add(const Duration(days: 14));
    healingProvider.evaluateRollovers(now: week3Date);
    healingProvider.recordPhotoTaken(now: week3Date);
    await healingProvider.pendingWrites;

    // 3. Journal: add 3 reflections -> avg before = 7.0, avg after = 3.7, avg drop = -3.3 pts.
    final journalProvider = JournalProvider();
    await journalProvider.initialize();
    journalProvider.addEntry(
      trigger: 'Morning departure',
      worry: 'Did I turn off the stove?',
      anxietyBefore: 8,
      anxietyAfter: 4,
      createdAt: DateTime(2026, 11, 12, 8, 30),
    );
    journalProvider.addEntry(
      trigger: 'Leaving for errands',
      worry: 'Is the front door locked?',
      anxietyBefore: 6,
      anxietyAfter: 3,
      createdAt: DateTime(2026, 11, 13, 14, 15),
    );
    journalProvider.addEntry(
      trigger: 'Before bed',
      worry: 'Are the windows closed?',
      anxietyBefore: 7,
      anxietyAfter: 4,
      createdAt: DateTime(2026, 11, 14, 22, 0),
    );
    await journalProvider.pendingWrites;

    await tester.pumpWidget(
      await buildApp(
        checklistProvider: checklistProvider,
        healingProvider: healingProvider,
        journalProvider: journalProvider,
      ),
    );
    await tester.pumpAndSettle();

    // Open Progress & Insights screen.
    await tester.tap(find.byTooltip('Progress & Insights'));
    await tester.pumpAndSettle();

    // Daily Routine Summary Card assertions.
    expect(find.text('3 / 6 tasks completed'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    // Healing Mode Progress Card assertions.
    expect(find.text('Week 3'), findsOneWidget);
    expect(find.text('5 → 3 photos/day'), findsOneWidget);
    expect(find.text('40% reduction'), findsOneWidget);
    expect(find.text('1 / 3 used today'), findsOneWidget);
    expect(find.text('Trust Streak'), findsOneWidget);
    expect(find.text('14 days without quota reset'), findsOneWidget);
    expect(find.text('Best: 14 days'), findsOneWidget);

    // Scroll down to ensure Journal Analytics Card and chart are visible.
    await tester.scrollUntilVisible(
      find.text('Anxiety Trend (Last 3)'),
      200,
    );
    await tester.pumpAndSettle();

    // Journal Analytics Card assertions.
    expect(find.text('Total Reflections'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('7.0 → 3.7'), findsOneWidget);
    expect(find.text('-3.3 pts'), findsOneWidget);
    expect(find.text('Before'), findsOneWidget);
    expect(find.text('After'), findsOneWidget);
    expect(find.text('11/12'), findsOneWidget);
    expect(find.text('11/13'), findsOneWidget);
    expect(find.text('11/14'), findsOneWidget);
  });

  testWidgets(
      'preserves and displays subtle best streak badge when Healing Mode is inactive',
      (WidgetTester tester) async {
    final startDate = DateTime(2026, 11, 1, 9, 0);
    final healingProvider = HealingProvider();
    await healingProvider.initialize(now: startDate);
    healingProvider.enableHealingMode(
      initialDailyQuota: 5,
      weeklyDecrement: 1,
      now: startDate,
    );
    healingProvider.evaluateRollovers(
      now: startDate.add(const Duration(days: 5)),
    );
    healingProvider.disableHealingMode();
    await healingProvider.pendingWrites;

    await tester.pumpWidget(
      await buildApp(healingProvider: healingProvider),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Progress & Insights'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Healing Mode is currently inactive.'),
        findsOneWidget);
    expect(find.text('Best streak: 5 days'), findsOneWidget);
  });
}
