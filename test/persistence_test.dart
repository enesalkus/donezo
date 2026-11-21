import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:donezo/providers/checklist_provider.dart';
import 'package:donezo/providers/theme_provider.dart';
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

  group('ThemeProvider persistence', () {
    test('persists dark mode preference across restarts', () async {
      final firstInstance = ThemeProvider();
      await firstInstance.initialize();
      expect(firstInstance.isDarkMode, isFalse);

      firstInstance.toggleTheme();
      expect(firstInstance.isDarkMode, isTrue);

      // Simulate fresh app restart.
      final secondInstance = ThemeProvider();
      await secondInstance.initialize();
      expect(secondInstance.isDarkMode, isTrue);
      expect(secondInstance.themeMode, ThemeMode.dark);

      secondInstance.setThemeMode(ThemeMode.light);

      final thirdInstance = ThemeProvider();
      await thirdInstance.initialize();
      expect(thirdInstance.isDarkMode, isFalse);
      expect(thirdInstance.themeMode, ThemeMode.light);
    });
  });

  group('ChecklistProvider SQLite + SharedPreferences persistence', () {
    test('seeds defaults only on first launch and respects deleting all tasks',
        () async {
      final firstLaunch = ChecklistProvider();
      await firstLaunch.initialize();
      expect(firstLaunch.allItems.length, 12);

      // Delete every task intentionally.
      final allIds = firstLaunch.allItems.map((e) => e.id).toList();
      for (final id in allIds) {
        firstLaunch.deleteTask(id);
      }
      await firstLaunch.pendingWrites;
      expect(firstLaunch.allItems, isEmpty);

      // Simulate restart: default tasks must NOT reappear.
      final secondLaunch = ChecklistProvider();
      await secondLaunch.initialize();
      expect(secondLaunch.allItems, isEmpty);
    });

    test('persists add, toggle, mode switch, and reset across restarts',
        () async {
      final provider = ChecklistProvider();
      await provider.initialize();

      // Add a new task, toggle an existing task, and switch to Vacation Mode.
      provider.addTask(title: 'Check garage door', isVacationItem: false);
      provider.toggleTask('daily_1');
      provider.setVacationMode(true);
      await provider.pendingWrites;

      // Simulate restart and verify everything persisted.
      final restarted = ChecklistProvider();
      await restarted.initialize();

      expect(restarted.isVacationMode, isTrue);
      expect(
        restarted.allItems.any((i) => i.title == 'Check garage door'),
        isTrue,
      );

      final daily1 = restarted.allItems.firstWhere((i) => i.id == 'daily_1');
      expect(daily1.isCompleted, isTrue);
      expect(daily1.completedAt, isNotNull);

      // Reset daily list and verify persistence.
      restarted.setVacationMode(false);
      restarted.resetCurrentList();
      await restarted.pendingWrites;

      final afterReset = ChecklistProvider();
      await afterReset.initialize();
      final daily1AfterReset =
          afterReset.allItems.firstWhere((i) => i.id == 'daily_1');
      expect(daily1AfterReset.isCompleted, isFalse);
      expect(daily1AfterReset.completedAt, isNull);
    });
  });
}
