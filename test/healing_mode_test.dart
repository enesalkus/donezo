import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:donezo/main.dart';
import 'package:donezo/providers/checklist_provider.dart';
import 'package:donezo/providers/healing_provider.dart';
import 'package:donezo/providers/theme_provider.dart';
import 'package:donezo/screens/calming_center_screen.dart';
import 'package:donezo/services/database_helper.dart';
import 'package:donezo/widgets/healing_mode_card.dart';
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

  group('HealingProvider daily quota & custom weekly step-down algorithm', () {
    test('resets photosUsedToday on new calendar day while keeping currentDailyQuota',
        () async {
      final day1 = DateTime(2026, 11, 1, 22, 30);
      final provider = HealingProvider();
      await provider.initialize(now: day1);

      provider.enableHealingMode(
        initialDailyQuota: 5,
        weeklyDecrement: 2,
        now: day1,
      );
      provider.recordPhotoTaken(now: day1);
      provider.recordPhotoTaken(now: day1);
      await provider.pendingWrites;

      expect(provider.currentDailyQuota, 5);
      expect(provider.weeklyDecrement, 2);
      expect(provider.photosUsedToday, 2);
      expect(provider.remainingPhotosToday, 3);
      expect(provider.lastQuotaDate, '2026-11-01');

      // Same calendar day: no reset.
      expect(
        provider.evaluateRollovers(now: DateTime(2026, 11, 1, 23, 55)),
        isFalse,
      );
      expect(provider.photosUsedToday, 2);

      // Next calendar day (even < 24 hours later): resets photosUsedToday to 0, keeps daily quota at 5.
      final day2 = DateTime(2026, 11, 2, 7, 15);
      expect(provider.evaluateRollovers(now: day2), isTrue);
      await provider.pendingWrites;

      expect(provider.weekNumber, 1);
      expect(provider.currentDailyQuota, 5);
      expect(provider.photosUsedToday, 0);
      expect(provider.remainingPhotosToday, 5);
      expect(provider.lastQuotaDate, '2026-11-02');

      // Confirm persisted across restart.
      final restarted = HealingProvider();
      await restarted.initialize(now: day2);
      expect(restarted.isEnabled, isTrue);
      expect(restarted.currentDailyQuota, 5);
      expect(restarted.photosUsedToday, 0);
      expect(restarted.lastQuotaDate, '2026-11-02');
    });

    test('steps down daily quota by custom weeklyDecrement and clamps at 0',
        () async {
      final startDate = DateTime(2026, 11, 1, 9, 0);
      final provider = HealingProvider();
      await provider.initialize(now: startDate);

      provider.enableHealingMode(
        initialDailyQuota: 5,
        weeklyDecrement: 2,
        now: startDate,
      );
      provider.recordPhotoTaken(now: startDate);
      await provider.pendingWrites;

      // Day 6: still Week 1, quota remains 5, daily counter reset.
      expect(
        provider.evaluateRollovers(
          now: startDate.add(const Duration(days: 6)),
        ),
        isTrue,
      );
      expect(provider.weekNumber, 1);
      expect(provider.currentDailyQuota, 5);
      expect(provider.photosUsedToday, 0);

      // Day 7: rolls over to Week 2, daily quota steps down 5 - 2 = 3.
      expect(
        provider.evaluateRollovers(
          now: startDate.add(const Duration(days: 7)),
        ),
        isTrue,
      );
      await provider.pendingWrites;

      expect(provider.weekNumber, 2);
      expect(provider.currentDailyQuota, 3);
      expect(provider.photosUsedToday, 0);
      expect(provider.remainingPhotosToday, 3);

      // Day 21 (2 more weeks elapsed -> -4 from 3 -> clamped at 0).
      final restarted = HealingProvider();
      await restarted.initialize(
        now: startDate.add(const Duration(days: 21)),
      );
      expect(restarted.weekNumber, 4);
      expect(restarted.currentDailyQuota, 0);
      expect(restarted.remainingPhotosToday, 0);
      expect(restarted.canTakePhoto, isFalse);
    });

    test('persists resetTodayQuota and disableHealingMode across restarts',
        () async {
      final startDate = DateTime(2026, 11, 1, 10, 0);
      final provider = HealingProvider();
      await provider.initialize(now: startDate);

      provider.enableHealingMode(
        initialDailyQuota: 4,
        weeklyDecrement: 1,
        now: startDate,
      );
      provider.recordPhotoTaken(now: startDate);
      provider.recordPhotoTaken(now: startDate);
      await provider.pendingWrites;
      expect(provider.photosUsedToday, 2);

      provider.resetTodayQuota(now: startDate);
      await provider.pendingWrites;
      expect(provider.photosUsedToday, 0);
      expect(provider.remainingPhotosToday, 4);

      final afterReset = HealingProvider();
      await afterReset.initialize(now: startDate);
      expect(afterReset.isEnabled, isTrue);
      expect(afterReset.photosUsedToday, 0);
      expect(afterReset.currentDailyQuota, 4);

      afterReset.disableHealingMode();
      await afterReset.pendingWrites;
      expect(afterReset.isEnabled, isFalse);
      expect(afterReset.canTakePhoto, isTrue);

      final afterDisable = HealingProvider();
      await afterDisable.initialize(now: startDate);
      expect(afterDisable.isEnabled, isFalse);
      expect(afterDisable.weekNumber, 1);
      expect(afterDisable.canTakePhoto, isTrue);
    });
  });

  group('HealingProvider Non-Punitive Trust Streak', () {
    test(
        'increments across skipped days and resets current streak on quota reset or disable while preserving best streak',
        () async {
      final day1 = DateTime(2026, 11, 1, 9, 0);
      final provider = HealingProvider();
      await provider.initialize(now: day1);

      // Enabling Healing Mode starts streak at 0.
      provider.enableHealingMode(
        initialDailyQuota: 5,
        weeklyDecrement: 1,
        now: day1,
      );
      await provider.pendingWrites;
      expect(provider.healingStreakDays, 0);
      expect(provider.bestHealingStreakDays, 0);

      // Advance 1 calendar day -> streak becomes 1, best becomes 1.
      final day2 = DateTime(2026, 11, 2, 10, 0);
      expect(provider.evaluateRollovers(now: day2), isTrue);
      await provider.pendingWrites;
      expect(provider.healingStreakDays, 1);
      expect(provider.bestHealingStreakDays, 1);

      // Skip 3 calendar days without opening app -> non-punitive: increments by 3 (1 -> 4).
      final day5 = DateTime(2026, 11, 5, 18, 0);
      expect(provider.evaluateRollovers(now: day5), isTrue);
      await provider.pendingWrites;
      expect(provider.healingStreakDays, 4);
      expect(provider.bestHealingStreakDays, 4);

      // Confirm persisted across restart.
      final restarted = HealingProvider();
      await restarted.initialize(now: day5);
      expect(restarted.healingStreakDays, 4);
      expect(restarted.bestHealingStreakDays, 4);

      // Resetting today's quota resets current streak to 0, preserves best (4).
      restarted.resetTodayQuota(now: day5);
      await restarted.pendingWrites;
      expect(restarted.healingStreakDays, 0);
      expect(restarted.bestHealingStreakDays, 4);

      // Advance 2 more days -> current streak is 2, best remains 4.
      final day7 = DateTime(2026, 11, 7, 11, 0);
      expect(restarted.evaluateRollovers(now: day7), isTrue);
      await restarted.pendingWrites;
      expect(restarted.healingStreakDays, 2);
      expect(restarted.bestHealingStreakDays, 4);

      // Disabling Healing Mode resets current streak to 0, preserves best (4).
      restarted.disableHealingMode();
      await restarted.pendingWrites;
      expect(restarted.healingStreakDays, 0);
      expect(restarted.bestHealingStreakDays, 4);

      // Re-enabling starts current streak at 0 and still preserves best (4).
      final afterRestart = HealingProvider();
      await afterRestart.initialize(now: day7);
      expect(afterRestart.healingStreakDays, 0);
      expect(afterRestart.bestHealingStreakDays, 4);
      afterRestart.enableHealingMode(
        initialDailyQuota: 5,
        weeklyDecrement: 1,
        now: day7,
      );
      await afterRestart.pendingWrites;
      expect(afterRestart.healingStreakDays, 0);
      expect(afterRestart.bestHealingStreakDays, 4);
    });
  });

  group('HealingModeCard, two-step confirmations & animated SOS overlay', () {
    Future<MindSafeApp> buildApp({
      HealingProvider? healingProvider,
    }) async {
      final themeProvider = ThemeProvider();
      final checklistProvider = ChecklistProvider();
      final healing = healingProvider ?? HealingProvider();
      await Future.wait([
        themeProvider.initialize(),
        checklistProvider.initialize(),
        healing.initialize(),
      ]);
      return MindSafeApp(
        themeProvider: themeProvider,
        checklistProvider: checklistProvider,
        healingProvider: healing,
      );
    }

    testWidgets(
        'configures daily quota & weekly decrement and enforces two-step Reset Quota confirmation',
        (WidgetTester tester) async {
      await tester.pumpWidget(await buildApp());
      await tester.pumpAndSettle();

      // Open setup dialog from inactive HealingModeCard.
      await tester.tap(find.byType(HealingModeCard));
      await tester.pumpAndSettle();

      expect(find.text('5 photos / day'), findsOneWidget);
      expect(find.text('-1 photo / week'), findsOneWidget);

      // Increase weekly reduction to 2 photos/week.
      await tester.tap(find.byTooltip('Increase weekly reduction'));
      await tester.pumpAndSettle();
      expect(find.text('-2 photos / week'), findsOneWidget);

      // Start Healing Mode.
      await tester.tap(find.widgetWithText(FilledButton, 'Start Healing Mode'));
      await tester.pumpAndSettle();

      expect(find.text('Healing Mode Active'), findsOneWidget);
      expect(find.text('Week 1 • 5 / 5 photos left today'), findsOneWidget);
      expect(find.text('-2/week'), findsOneWidget);

      // Step 1: Tap Reset Quota -> opens "Reset Today's Quota?" dialog.
      await tester.tap(find.text('Reset Quota'));
      await tester.pumpAndSettle();
      expect(find.text("Reset Today's Quota?"), findsOneWidget);

      // Confirm Step 1 -> opens Step 2 ("Are You Sure?") with scaled foreground SosButton.
      await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
      await tester.pumpAndSettle();
      expect(find.text('Are You Sure?'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Yes, Reset'), findsOneWidget);

      // Verify elevated foreground SosButton is scaled > 1.0x above the dimmed dialog.
      final animatedScale = tester.widget<AnimatedScale>(
        find.ancestor(
          of: find.byType(SosButton).last,
          matching: find.byType(AnimatedScale),
        ),
      );
      expect(animatedScale.scale, greaterThan(1.1));

      // Confirm Step 2 -> resets today's quota.
      await tester.tap(find.widgetWithText(FilledButton, 'Yes, Reset'));
      await tester.pumpAndSettle();
      expect(find.text('Are You Sure?'), findsNothing);
      expect(find.text("Today's photo quota has been reset."), findsOneWidget);
    });

    testWidgets(
        'enforces two-step Turn Off confirmation and navigates via animated foreground SosButton',
        (WidgetTester tester) async {
      final healingProvider = HealingProvider();
      await healingProvider.initialize();
      healingProvider.enableHealingMode(
        initialDailyQuota: 5,
        weeklyDecrement: 1,
      );
      await healingProvider.pendingWrites;

      await tester.pumpWidget(await buildApp(healingProvider: healingProvider));
      await tester.pumpAndSettle();

      // Step 1: Tap active HealingModeCard -> opens "Pause Healing Mode?".
      await tester.tap(find.text('Healing Mode Active'));
      await tester.pumpAndSettle();
      expect(find.text('Pause Healing Mode?'), findsOneWidget);

      // Tap "Turn Off Anyway" -> opens Step 2 ("Are You Sure?").
      await tester.tap(find.text('Turn Off Anyway'));
      await tester.pumpAndSettle();
      expect(find.text('Are You Sure?'), findsOneWidget);
      expect(find.text('Yes, Turn Off'), findsOneWidget);

      // Tap foreground SosButton during Step 2 -> plays scale animation, dismisses dialog, opens CalmingCenterScreen.
      await tester.tap(find.byType(SosButton).last);
      await tester.pumpAndSettle();

      expect(find.text('Are You Sure?'), findsNothing);
      expect(find.byType(CalmingCenterScreen), findsOneWidget);
      expect(healingProvider.isEnabled, isTrue);

      // Return to HomeScreen and complete two-step Turn Off.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Healing Mode Active'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Turn Off Anyway'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Yes, Turn Off'));
      await tester.pumpAndSettle();

      expect(healingProvider.isEnabled, isFalse);
      expect(find.text('Healing Mode'), findsOneWidget);
    });

    testWidgets('shows daily quota-reached dialog when daily quota is exhausted',
        (WidgetTester tester) async {
      final healingProvider = HealingProvider();
      await healingProvider.initialize();
      healingProvider.enableHealingMode(
        initialDailyQuota: 2,
        weeklyDecrement: 1,
      );
      healingProvider.recordPhotoTaken();
      healingProvider.recordPhotoTaken();
      await healingProvider.pendingWrites;

      await tester.pumpWidget(await buildApp(healingProvider: healingProvider));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.camera_alt_outlined).first);
      await tester.pumpAndSettle();

      expect(find.text('Daily Photo Quota Reached'), findsOneWidget);
      expect(
        find.text(
          "You've reached your photo quota for today. Trust your memory—you've got this. Your quota will refresh tomorrow.",
        ),
        findsOneWidget,
      );
      expect(find.text('Open Calming Center'), findsOneWidget);
    });
  });
}
