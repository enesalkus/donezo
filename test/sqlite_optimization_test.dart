import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:donezo/models/check_item.dart';
import 'package:donezo/services/database_helper.dart';

void main() {
  late Directory tempDir;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('donezo_sqlite_opt_test_');
    await DatabaseHelper.instance.resetForTesting();
  });

  tearDown(() async {
    await DatabaseHelper.instance.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  Future<Set<String>> fetchIndexNames(Database db) async {
    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'index'",
    );
    return rows.map((row) => row['name'] as String).toSet();
  }

  group('SQLite performance indexes & safe migration', () {
    test('creates idx_journal_created_at and idx_checklist_completed on fresh DB',
        () async {
      final db = await DatabaseHelper.instance.database;
      final indexes = await fetchIndexNames(db);

      expect(indexes, contains(DatabaseHelper.idxJournalCreatedAt));
      expect(indexes, contains(DatabaseHelper.idxChecklistCompleted));
    });

    test('adds both indexes cleanly when upgrading from v3 without data loss',
        () async {
      final legacyDbPath = p.join(tempDir.path, 'legacy_v3.db');

      // Seed a legacy v3 database without performance indexes.
      final legacyDb = await openDatabase(
        legacyDbPath,
        version: 3,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE ${DatabaseHelper.tableCheckItems} (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              isCompleted INTEGER NOT NULL,
              completedAt TEXT,
              isVacationItem INTEGER NOT NULL,
              photoPath TEXT,
              nfcTagId TEXT
            )
          ''');
          await db.execute('''
            CREATE TABLE ${DatabaseHelper.tableJournalEntries} (
              id TEXT PRIMARY KEY,
              "trigger" TEXT NOT NULL,
              worry TEXT NOT NULL,
              anxietyBefore INTEGER NOT NULL,
              anxietyAfter INTEGER NOT NULL,
              createdAt TEXT NOT NULL
            )
          ''');
        },
      );

      await legacyDb.insert(DatabaseHelper.tableCheckItems, {
        'id': 'legacy_task_1',
        'title': 'Lock the front door',
        'isCompleted': 1,
        'completedAt': DateTime(2026, 11, 20, 8, 0).toIso8601String(),
        'isVacationItem': 0,
        'photoPath': '/tmp/existing.jpg',
        'nfcTagId': null,
      });
      await legacyDb.insert(DatabaseHelper.tableJournalEntries, {
        'id': 'legacy_journal_1',
        'trigger': 'Left home in a rush',
        'worry': 'Did I lock the door?',
        'anxietyBefore': 8,
        'anxietyAfter': 3,
        'createdAt': DateTime(2026, 11, 20, 8, 15).toIso8601String(),
      });

      final legacyIndexes = await fetchIndexNames(legacyDb);
      expect(legacyIndexes, isNot(contains(DatabaseHelper.idxJournalCreatedAt)));
      expect(
        legacyIndexes,
        isNot(contains(DatabaseHelper.idxChecklistCompleted)),
      );
      await legacyDb.close();

      // Open via DatabaseHelper (v4) to trigger onUpgrade migration.
      await DatabaseHelper.instance.resetForTesting(
        inMemory: false,
        customPath: legacyDbPath,
      );
      final upgradedDb = await DatabaseHelper.instance.database;

      final upgradedIndexes = await fetchIndexNames(upgradedDb);
      expect(upgradedIndexes, contains(DatabaseHelper.idxJournalCreatedAt));
      expect(upgradedIndexes, contains(DatabaseHelper.idxChecklistCompleted));

      // Verify zero data loss for both tables.
      final items = await DatabaseHelper.instance.getAllItems();
      expect(items.length, 1);
      expect(items.first.id, 'legacy_task_1');
      expect(items.first.photoPath, '/tmp/existing.jpg');

      final entries = await DatabaseHelper.instance.getJournalEntries();
      expect(entries.length, 1);
      expect(entries.first.id, 'legacy_journal_1');
      expect(entries.first.trigger, 'Left home in a rush');
    });
  });

  group('Atomic batch & transaction operations', () {
    test('clearPhotoPaths atomically clears only targeted item IDs', () async {
      final completedAt = DateTime(2026, 11, 28, 9, 0);
      await DatabaseHelper.instance.insertItems([
        CheckItem(
          id: 'task_1',
          title: 'Lock door',
          isCompleted: true,
          completedAt: completedAt,
          photoPath: '/tmp/photo_1.jpg',
        ),
        CheckItem(
          id: 'task_2',
          title: 'Turn off stove',
          isCompleted: true,
          completedAt: completedAt,
          photoPath: '/tmp/photo_2.jpg',
        ),
        CheckItem(
          id: 'task_3',
          title: 'Unplug iron',
          isCompleted: true,
          completedAt: completedAt,
          photoPath: '/tmp/photo_3.jpg',
        ),
      ]);

      await DatabaseHelper.instance.clearPhotoPaths(['task_1', 'task_3']);

      final items = await DatabaseHelper.instance.getAllItems();
      final byId = {for (final item in items) item.id: item};

      expect(byId['task_1']!.photoPath, isNull);
      expect(byId['task_1']!.isCompleted, isTrue);
      expect(byId['task_1']!.completedAt, completedAt);

      expect(byId['task_2']!.photoPath, '/tmp/photo_2.jpg');

      expect(byId['task_3']!.photoPath, isNull);
      expect(byId['task_3']!.isCompleted, isTrue);
    });

    test('bulk resetItems and resetAllItems persist cleanly in transactions',
        () async {
      final completedAt = DateTime(2026, 11, 28, 10, 0);
      await DatabaseHelper.instance.insertItems([
        CheckItem(
          id: 'daily_1',
          title: 'Lock door',
          isCompleted: true,
          completedAt: completedAt,
          isVacationItem: false,
          photoPath: '/tmp/daily_1.jpg',
        ),
        CheckItem(
          id: 'vacation_1',
          title: 'Turn off water valve',
          isCompleted: true,
          completedAt: completedAt,
          isVacationItem: true,
          photoPath: '/tmp/vacation_1.jpg',
        ),
      ]);

      // Reset only daily items.
      await DatabaseHelper.instance.resetItems(isVacationItem: false);
      var byId = {
        for (final item in await DatabaseHelper.instance.getAllItems())
          item.id: item,
      };
      expect(byId['daily_1']!.isCompleted, isFalse);
      expect(byId['daily_1']!.completedAt, isNull);
      expect(byId['daily_1']!.photoPath, isNull);
      expect(byId['vacation_1']!.isCompleted, isTrue);
      expect(byId['vacation_1']!.photoPath, '/tmp/vacation_1.jpg');

      // Reset all items atomically.
      await DatabaseHelper.instance.resetAllItems();
      byId = {
        for (final item in await DatabaseHelper.instance.getAllItems())
          item.id: item,
      };
      expect(byId['vacation_1']!.isCompleted, isFalse);
      expect(byId['vacation_1']!.completedAt, isNull);
      expect(byId['vacation_1']!.photoPath, isNull);
    });
  });
}
