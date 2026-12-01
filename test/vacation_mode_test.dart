import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:donezo/main.dart';
import 'package:donezo/providers/checklist_provider.dart';
import 'package:donezo/providers/healing_provider.dart';
import 'package:donezo/providers/journal_provider.dart';
import 'package:donezo/providers/theme_provider.dart';
import 'package:donezo/screens/insights_screen.dart';
import 'package:donezo/screens/worry_journal_screen.dart';
import 'package:donezo/services/database_helper.dart';
import 'package:donezo/services/photo_service.dart';

void main() {
  late Directory tempDocsDir;
  late Directory evidenceDir;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseHelper.instance.resetForTesting();
    tempDocsDir = Directory.systemTemp.createTempSync('donezo_vacation_test_');
    evidenceDir = Directory(p.join(tempDocsDir.path, 'evidence_photos'));
    evidenceDir.createSync(recursive: true);
  });

  tearDown(() async {
    await DatabaseHelper.instance.close();
    if (tempDocsDir.existsSync()) {
      tempDocsDir.deleteSync(recursive: true);
    }
  });

  File createPhoto(String name, {DateTime? modifiedAt}) {
    final file = File(p.join(evidenceDir.path, name));
    file.writeAsBytesSync(<int>[1, 2, 3, 4], flush: true);
    if (modifiedAt != null) {
      file.setLastModifiedSync(modifiedAt);
    }
    return file;
  }

  group('Vacation Mode provider isolation & photo cleanup pause', () {
    test(
        'entering Vacation Mode clears completions, NFC flags, photos, and cancels today daily tracking while preserving prior streak',
        () async {
      final day1 = DateTime(2026, 11, 1, 9, 0);
      final day4 = DateTime(2026, 11, 4, 10, 0);
      final photoService = PhotoService(
        documentsDirectoryProvider: () async => tempDocsDir,
      );

      final checklist = ChecklistProvider(photoService: photoService);
      final healing = HealingProvider();
      await Future.wait([
        checklist.initialize(now: day4),
        healing.initialize(now: day1),
      ]);

      // Build 3 days of Healing Mode streak and use 2 photos today.
      healing.enableHealingMode(
        initialDailyQuota: 5,
        weeklyDecrement: 1,
        now: day1,
      );
      healing.evaluateRollovers(now: day4);
      healing.recordPhotoTaken(now: day4);
      healing.recordPhotoTaken(now: day4);
      await healing.pendingWrites;
      expect(healing.healingStreakDays, 3);
      expect(healing.photosUsedToday, 2);

      // Complete tasks with photo and NFC verification.
      final dailyPhoto = createPhoto('daily_before_trip.jpg');
      checklist.attachPhotoToTask('daily_1', dailyPhoto.path);
      checklist.linkNfcTag('daily_2', 'TAG001');
      checklist.verifyByNfcTag('TAG001');
      await checklist.pendingWrites;

      // Enter Vacation Mode.
      checklist.enterVacationMode();
      healing.pauseForVacation(now: day4);
      await Future.wait([checklist.pendingWrites, healing.pendingWrites]);

      expect(checklist.isVacationMode, isTrue);
      expect(dailyPhoto.existsSync(), isFalse);
      for (final item in checklist.allItems) {
        expect(item.isCompleted, isFalse);
        expect(item.verifiedByNfc, isFalse);
        expect(item.photoPath, isNull);
      }

      // Today's daily usage discarded, prior 3-day streak preserved, tracking paused.
      expect(healing.isPausedForVacation, isTrue);
      expect(healing.photosUsedToday, 0);
      expect(healing.healingStreakDays, 3);
      expect(healing.bestHealingStreakDays, 3);
    });

    test(
        'during Vacation Mode streaks/stats stay paused, 48h photo cleanup is skipped, and Worry Journal remains active',
        () async {
      final start = DateTime(2026, 11, 1, 9, 0);
      final tenDaysLater = DateTime(2026, 11, 11, 12, 0);
      final photoService = PhotoService(
        documentsDirectoryProvider: () async => tempDocsDir,
      );

      final checklist = ChecklistProvider(photoService: photoService);
      final healing = HealingProvider();
      final journal = JournalProvider();
      await Future.wait([
        checklist.initialize(now: start),
        healing.initialize(now: start),
        journal.initialize(),
      ]);

      healing.enableHealingMode(
        initialDailyQuota: 5,
        weeklyDecrement: 1,
        now: start,
      );
      healing.evaluateRollovers(now: start.add(const Duration(days: 2)));
      expect(healing.healingStreakDays, 2);

      // Enter Vacation Mode on Day 3.
      final vacationStart = start.add(const Duration(days: 2));
      checklist.enterVacationMode();
      healing.pauseForVacation(now: vacationStart);
      await Future.wait([checklist.pendingWrites, healing.pendingWrites]);

      // Attach a vacation reassurance photo dated 10 days old (well past 48h).
      final tripPhoto = createPhoto(
        'vacation_valve.jpg',
        modifiedAt: vacationStart,
      );
      checklist.attachPhotoToTask('vacation_1', tripPhoto.path);
      await checklist.pendingWrites;

      // 10 days pass while on vacation:
      // 1) Healing Mode rollovers and photo recording stay paused.
      expect(healing.evaluateRollovers(now: tenDaysLater), isFalse);
      healing.recordPhotoTaken(now: tenDaysLater);
      expect(healing.healingStreakDays, 2);
      expect(healing.weekNumber, 1);
      expect(healing.currentDailyQuota, 5);
      expect(healing.photosUsedToday, 0);
      expect(healing.canTakePhoto, isTrue);

      // 2) 48-hour photo cleanup is skipped while in Vacation Mode.
      await checklist.cleanupExpiredPhotos(now: tenDaysLater);
      expect(tripPhoto.existsSync(), isTrue);
      expect(
        checklist.allItems.firstWhere((i) => i.id == 'vacation_1').photoPath,
        tripPhoto.path,
      );

      // 3) CBT Worry Journal works normally during Vacation Mode.
      journal.addEntry(
        trigger: 'At the airport gate',
        worry: 'Did I shut the main water valve?',
        anxietyBefore: 7,
        anxietyAfter: 3,
        createdAt: tenDaysLater,
      );
      await journal.pendingWrites;
      expect(journal.entries.length, 1);
      expect(journal.entries.first.trigger, 'At the airport gate');

      // Exit Vacation Mode: clears vacation completions/photos & resumes daily mode.
      checklist.exitVacationMode();
      healing.resumeFromVacation(now: tenDaysLater);
      await Future.wait([checklist.pendingWrites, healing.pendingWrites]);

      expect(checklist.isVacationMode, isFalse);
      expect(tripPhoto.existsSync(), isFalse);
      final v1 = checklist.allItems.firstWhere((i) => i.id == 'vacation_1');
      expect(v1.isCompleted, isFalse);
      expect(v1.photoPath, isNull);

      expect(healing.isPausedForVacation, isFalse);
      expect(healing.healingStreakDays, 2);
      // Advancing 1 day AFTER returning increments streak normally again (2 -> 3).
      expect(
        healing.evaluateRollovers(
          now: tenDaysLater.add(const Duration(days: 1)),
        ),
        isTrue,
      );
      expect(healing.healingStreakDays, 3);
    });
  });

  group('Vacation Mode confirmation dialogs & UI indicators', () {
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
        'requires confirmation to enter/exit Vacation Mode, cancels cleanly, and shows pause banners',
        (WidgetTester tester) async {
      final checklist = ChecklistProvider();
      final healing = HealingProvider();
      await Future.wait([checklist.initialize(), healing.initialize()]);

      checklist.toggleTask('daily_1');
      healing.enableHealingMode(initialDailyQuota: 5);
      await Future.wait([checklist.pendingWrites, healing.pendingWrites]);

      await tester.pumpWidget(
        await buildApp(
          checklistProvider: checklist,
          healingProvider: healing,
        ),
      );
      await tester.pumpAndSettle();

      // Tap Vacation Mode tab -> confirmation dialog appears.
      await tester.tap(find.text('Vacation Mode'));
      await tester.pumpAndSettle();
      expect(find.text('Switch to Vacation Mode?'), findsOneWidget);

      // Cancel leaves state completely untouched.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(checklist.isVacationMode, isFalse);
      expect(
        checklist.allItems.firstWhere((i) => i.id == 'daily_1').isCompleted,
        isTrue,
      );

      // Tap Vacation Mode tab again and confirm.
      await tester.tap(find.text('Vacation Mode'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Switch to Vacation'));
      await tester.pumpAndSettle();

      expect(checklist.isVacationMode, isTrue);
      expect(healing.isPausedForVacation, isTrue);
      expect(
        checklist.allItems.firstWhere((i) => i.id == 'daily_1').isCompleted,
        isFalse,
      );
      expect(find.text('Vacation Mode Active'), findsOneWidget);

      // Worry Journal remains accessible during Vacation Mode.
      await tester.tap(find.byTooltip('Worry Journal'));
      await tester.pumpAndSettle();
      expect(find.byType(WorryJournalScreen), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // InsightsScreen displays the Vacation Mode daily tracking paused notice.
      await tester.tap(find.byTooltip('Progress & Insights'));
      await tester.pumpAndSettle();
      expect(find.byType(InsightsScreen), findsOneWidget);
      expect(
        find.text('Daily Tracking Paused (Vacation Mode)'),
        findsOneWidget,
      );
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Complete a vacation task, then tap Daily Routine -> exit confirmation dialog.
      await tester.tap(find.text('Turn off the main water valve'));
      await tester.pumpAndSettle();
      expect(
        checklist.allItems.firstWhere((i) => i.id == 'vacation_1').isCompleted,
        isTrue,
      );

      await tester.tap(find.text('Daily Routine'));
      await tester.pumpAndSettle();
      expect(find.text('Return to Daily Routine?'), findsOneWidget);

      // Cancel keeps Vacation Mode active and task checked.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(checklist.isVacationMode, isTrue);
      expect(
        checklist.allItems.firstWhere((i) => i.id == 'vacation_1').isCompleted,
        isTrue,
      );

      // Confirm exit -> clears vacation completions and resumes Daily Routine.
      await tester.tap(find.text('Daily Routine'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Return to Daily'));
      await tester.pumpAndSettle();

      expect(checklist.isVacationMode, isFalse);
      expect(healing.isPausedForVacation, isFalse);
      expect(
        checklist.allItems.firstWhere((i) => i.id == 'vacation_1').isCompleted,
        isFalse,
      );
      expect(find.text('Vacation Mode Active'), findsNothing);
    });
  });
}
