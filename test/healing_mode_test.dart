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

  group('HealingProvider weekly step-down algorithm & persistence', () {
    test('steps down weekly quota by 1 per elapsed week and clamps at 0',
        () async {
      final startDate = DateTime(2026, 11, 1, 9, 0);
      final provider = HealingProvider();
      await provider.initialize(now: startDate);

      provider.enableHealingMode(7, now: startDate);
      provider.recordPhotoTaken();
      provider.recordPhotoTaken();
      provider.recordPhotoTaken();
      await provider.pendingWrites;

      expect(provider.isEnabled, isTrue);
      expect(provider.weekNumber, 1);
      expect(provider.initialQuota, 7);
      expect(provider.currentQuota, 7);
      expect(provider.photosUsed, 3);
      expect(provider.remainingPhotos, 4);
      expect(provider.canTakePhoto, isTrue);

      // Day 6: still Week 1, no rollover.
      expect(
        provider.evaluateWeeklyRollover(
          now: startDate.add(const Duration(days: 6)),
        ),
        isFalse,
      );
      expect(provider.weekNumber, 1);
      expect(provider.currentQuota, 7);
      expect(provider.photosUsed, 3);

      // Day 7: rolls over to Week 2, quota drops to 6, photosUsed resets to 0.
      expect(
        provider.evaluateWeeklyRollover(
          now: startDate.add(const Duration(days: 7)),
        ),
        isTrue,
      );
      await provider.pendingWrites;

      expect(provider.weekNumber, 2);
      expect(provider.currentQuota, 6);
      expect(provider.photosUsed, 0);
      expect(provider.remainingPhotos, 6);
      expect(provider.weekStartDate, startDate.add(const Duration(days: 7)));

      // Verify rollover persisted across restart, and multi-week jump clamps at 0.
      final restarted = HealingProvider();
      await restarted.initialize(
        now: startDate.add(const Duration(days: 70)),
      );
      expect(restarted.isEnabled, isTrue);
      expect(restarted.weekNumber, 11);
      expect(restarted.currentQuota, 0);
      expect(restarted.photosUsed, 0);
      expect(restarted.remainingPhotos, 0);
      expect(restarted.canTakePhoto, isFalse);
    });

    test('enforces quota limit when photosUsed reaches currentQuota', () async {
      final startDate = DateTime(2026, 11, 1);
      final provider = HealingProvider();
      await provider.initialize(now: startDate);

      // Inactive Healing Mode allows unlimited photos.
      expect(provider.canTakePhoto, isTrue);

      provider.enableHealingMode(3, now: startDate);
      expect(provider.canTakePhoto, isTrue);
      expect(provider.remainingPhotos, 3);

      provider.recordPhotoTaken();
      provider.recordPhotoTaken();
      expect(provider.canTakePhoto, isTrue);
      expect(provider.remainingPhotos, 1);

      provider.recordPhotoTaken();
      await provider.pendingWrites;
      expect(provider.photosUsed, 3);
      expect(provider.remainingPhotos, 0);
      expect(provider.canTakePhoto, isFalse);
    });

    test('persists resetCurrentQuota and disableHealingMode across restarts',
        () async {
      final startDate = DateTime(2026, 11, 1);
      final provider = HealingProvider();
      await provider.initialize(now: startDate);

      provider.enableHealingMode(4, now: startDate);
      provider.recordPhotoTaken();
      provider.recordPhotoTaken();
      await provider.pendingWrites;
      expect(provider.photosUsed, 2);

      // Reset current quota back to 0 used.
      provider.resetCurrentQuota();
      await provider.pendingWrites;
      expect(provider.photosUsed, 0);
      expect(provider.remainingPhotos, 4);

      final afterReset = HealingProvider();
      await afterReset.initialize(now: startDate.add(const Duration(days: 1)));
      expect(afterReset.isEnabled, isTrue);
      expect(afterReset.photosUsed, 0);
      expect(afterReset.currentQuota, 4);

      // Disable Healing Mode and confirm persistence.
      afterReset.disableHealingMode();
      await afterReset.pendingWrites;
      expect(afterReset.isEnabled, isFalse);
      expect(afterReset.canTakePhoto, isTrue);

      final afterDisable = HealingProvider();
      await afterDisable.initialize(now: startDate.add(const Duration(days: 2)));
      expect(afterDisable.isEnabled, isFalse);
      expect(afterDisable.canTakePhoto, isTrue);
    });
  });

  group('HealingModeCard & elevated foreground SOS dialog overlay', () {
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
        'toggles inactive/active states and keeps foreground SosButton tappable above Reset Quota dialog',
        (WidgetTester tester) async {
      await tester.pumpWidget(await buildApp());
      await tester.pumpAndSettle();

      // Inactive HealingModeCard is shown below ChecklistProgressCard.
      expect(find.byType(HealingModeCard), findsOneWidget);
      expect(find.text('Healing Mode'), findsOneWidget);
      expect(
        find.text(
          'Ready to trust your memory? Gradually reduce photo-checking habits at your own pace.',
        ),
        findsOneWidget,
      );

      // Tap inactive card -> opens Healing Mode Setup Dialog.
      await tester.tap(find.byType(HealingModeCard));
      await tester.pumpAndSettle();
      expect(find.text('Start Healing Mode'), findsWidgets);
      expect(find.text('7 photos / week'), findsOneWidget);

      // Start Healing Mode with default quota (7).
      await tester.tap(find.widgetWithText(FilledButton, 'Start Healing Mode'));
      await tester.pumpAndSettle();

      // Card switches to active state with weekly progress and Reset Quota button.
      expect(find.text('Healing Mode Active'), findsOneWidget);
      expect(find.text('Week 1 • 7 / 7 photos left'), findsOneWidget);
      expect(find.text('Reset Quota'), findsOneWidget);

      // Tap Reset Quota -> opens confirmation dialog with elevated foreground SosButton.
      await tester.tap(find.text('Reset Quota'));
      await tester.pumpAndSettle();

      expect(find.text('Reset Weekly Quota?'), findsOneWidget);

      // Two SosButtons exist in the tree (HomeScreen underneath + foreground overlay on top).
      final overlaySos = find.byType(SosButton).last;
      expect(overlaySos, findsOneWidget);

      // Tapping foreground SosButton dismisses dialog and navigates to CalmingCenterScreen.
      await tester.tap(overlaySos);
      await tester.pumpAndSettle();

      expect(find.text('Reset Weekly Quota?'), findsNothing);
      expect(find.byType(CalmingCenterScreen), findsOneWidget);
      expect(find.text('Calming Center'), findsOneWidget);
    });

    testWidgets('shows supportive quota-reached dialog when quota is exhausted',
        (WidgetTester tester) async {
      final healingProvider = HealingProvider();
      await healingProvider.initialize();
      healingProvider.enableHealingMode(3);
      healingProvider.recordPhotoTaken();
      healingProvider.recordPhotoTaken();
      healingProvider.recordPhotoTaken();
      await healingProvider.pendingWrites;

      await tester.pumpWidget(await buildApp(healingProvider: healingProvider));
      await tester.pumpAndSettle();

      // Tap the first task's camera button when quota is 0 remaining.
      await tester.tap(find.byIcon(Icons.camera_alt_outlined).first);
      await tester.pumpAndSettle();

      expect(find.text('Weekly Photo Quota Reached'), findsOneWidget);
      expect(
        find.text(
          "You've reached your photo quota for this week. Trust your memory—you've got this.",
        ),
        findsOneWidget,
      );
      expect(find.text('Open Calming Center'), findsOneWidget);
    });
  });
}
