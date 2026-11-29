import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/check_item.dart';
import '../models/journal_entry.dart';

/// Singleton service managing the local offline-first SQLite database.
/// Encapsulates all table schemas, migrations, and CRUD operations so
/// providers and UI layers remain completely free of raw SQL.
class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();

  factory DatabaseHelper() => instance;

  static const String _databaseName = 'donezo_tracker.db';
  static const int _databaseVersion = 5;
  static const String tableCheckItems = 'check_items';
  static const String tableJournalEntries = 'journal_entries';
  static const String idxJournalCreatedAt = 'idx_journal_created_at';
  static const String idxChecklistCompleted = 'idx_checklist_completed';
  static const String idxChecklistNfcTag = 'idx_checklist_nfc_tag';

  Database? _database;
  Future<Database>? _openingFuture;
  String? _customPath;

  /// Returns the lazily initialized SQLite database instance.
  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _openingFuture ??= _initDatabase();
    _database = await _openingFuture;
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = _customPath ??
        p.join(await getDatabasesPath(), _databaseName);

    return openDatabase(
      dbPath,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Creates the initial schema for fresh installs.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableCheckItems (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        isCompleted INTEGER NOT NULL,
        completedAt TEXT,
        isVacationItem INTEGER NOT NULL,
        photoPath TEXT,
        nfcTagId TEXT,
        verifiedByNfc INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await _createJournalEntriesTable(db);
    await _createPerformanceIndexes(db);
    await _createNfcTagIndex(db);
  }

  /// Safely migrates existing databases without losing user data.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createJournalEntriesTable(db);
    } else if (oldVersion < 3) {
      await _migrateJournalEntriesV2ToV3(db);
    }
    if (oldVersion < 4) {
      await _createPerformanceIndexes(db);
    }
    if (oldVersion < 5) {
      await _migrateCheckItemsToV5(db);
    }
  }

  Future<void> _createPerformanceIndexes(Database db) async {
    await db.execute('''
      CREATE INDEX IF NOT EXISTS $idxJournalCreatedAt
      ON $tableJournalEntries (createdAt DESC)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS $idxChecklistCompleted
      ON $tableCheckItems (isCompleted)
    ''');
  }

  Future<void> _createNfcTagIndex(Database db) async {
    await db.execute('''
      CREATE INDEX IF NOT EXISTS $idxChecklistNfcTag
      ON $tableCheckItems (nfcTagId)
    ''');
  }

  /// Safely ensures `nfcTagId`, `verifiedByNfc`, and `idx_checklist_nfc_tag`
  /// exist on `check_items` without losing any existing task data.
  Future<void> _migrateCheckItemsToV5(Database db) async {
    final columnsInfo = await db.rawQuery('PRAGMA table_info($tableCheckItems)');
    final columnNames =
        columnsInfo.map((row) => row['name'] as String).toSet();

    if (!columnNames.contains('nfcTagId')) {
      await db.execute(
        'ALTER TABLE $tableCheckItems ADD COLUMN nfcTagId TEXT',
      );
    }
    if (!columnNames.contains('verifiedByNfc')) {
      await db.execute(
        'ALTER TABLE $tableCheckItems ADD COLUMN verifiedByNfc INTEGER NOT NULL DEFAULT 0',
      );
    }
    await _createNfcTagIndex(db);
  }

  Future<void> _createJournalEntriesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableJournalEntries (
        id TEXT PRIMARY KEY,
        "trigger" TEXT NOT NULL,
        worry TEXT NOT NULL,
        anxietyBefore INTEGER NOT NULL,
        anxietyAfter INTEGER NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');
  }

  /// Migrates v2 `journal_entries` (which had a NOT NULL `reframe` column)
  /// to the simplified v3 schema while preserving all existing entries.
  Future<void> _migrateJournalEntriesV2ToV3(Database db) async {
    await db.transaction((txn) async {
      await txn.execute(
        'ALTER TABLE $tableJournalEntries RENAME TO ${tableJournalEntries}_v2_backup',
      );
      await txn.execute('''
        CREATE TABLE $tableJournalEntries (
          id TEXT PRIMARY KEY,
          "trigger" TEXT NOT NULL,
          worry TEXT NOT NULL,
          anxietyBefore INTEGER NOT NULL,
          anxietyAfter INTEGER NOT NULL,
          createdAt TEXT NOT NULL
        )
      ''');
      await txn.execute('''
        INSERT INTO $tableJournalEntries (
          id, "trigger", worry, anxietyBefore, anxietyAfter, createdAt
        )
        SELECT id, "trigger", worry, anxietyBefore, anxietyAfter, createdAt
        FROM ${tableJournalEntries}_v2_backup
      ''');
      await txn.execute('DROP TABLE ${tableJournalEntries}_v2_backup');
    });
  }

  // ---------------------------------------------------------------------------
  // CRUD Operations
  // ---------------------------------------------------------------------------

  /// Retrieves all stored checklist items from SQLite.
  Future<List<CheckItem>> getAllItems() async {
    final db = await database;
    final maps = await db.query(tableCheckItems);
    return maps.map(CheckItem.fromMap).toList();
  }

  /// Inserts a single [CheckItem] into the database.
  Future<void> insertItem(CheckItem item) async {
    final db = await database;
    await db.insert(
      tableCheckItems,
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Inserts multiple [CheckItem] records atomically inside a transaction batch.
  /// Used for seeding initial default tasks on first launch.
  Future<void> insertItems(List<CheckItem> items) async {
    if (items.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final item in items) {
        batch.insert(
          tableCheckItems,
          item.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  /// Updates an existing [CheckItem] by its [CheckItem.id].
  Future<void> updateItem(CheckItem item) async {
    final db = await database;
    await db.update(
      tableCheckItems,
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  /// Atomically clears `photoPath` to `NULL` for all checklist items matching
  /// [itemIds] in a single SQLite transaction batch.
  Future<void> clearPhotoPaths(List<String> itemIds) async {
    if (itemIds.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final id in itemIds) {
        batch.update(
          tableCheckItems,
          const <String, Object?>{'photoPath': null},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  /// Permanently removes a [CheckItem] matching [id].
  Future<void> deleteItem(String id) async {
    final db = await database;
    await db.delete(
      tableCheckItems,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Resets completion state (`isCompleted = 0`, `completedAt = NULL`, `photoPath = NULL`)
  /// atomically inside a transaction batch for either a specific routine mode
  /// ([isVacationItem]) or all items.
  Future<void> resetItems({bool? isVacationItem}) async {
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      batch.update(
        tableCheckItems,
        const <String, Object?>{
          'isCompleted': 0,
          'completedAt': null,
          'photoPath': null,
          'verifiedByNfc': 0,
        },
        where: isVacationItem != null ? 'isVacationItem = ?' : null,
        whereArgs: isVacationItem != null ? [isVacationItem ? 1 : 0] : null,
      );
      await batch.commit(noResult: true);
    });
  }

  /// Convenience helper resetting all checklist items across both modes atomically.
  Future<void> resetAllItems() => resetItems();

  // ---------------------------------------------------------------------------
  // Worry Journal CRUD Operations
  // ---------------------------------------------------------------------------

  /// Retrieves all saved CBT Worry Journal entries ordered newest-first.
  Future<List<JournalEntry>> getJournalEntries() async {
    final db = await database;
    final maps = await db.query(
      tableJournalEntries,
      orderBy: 'createdAt DESC',
    );
    return maps.map(JournalEntry.fromMap).toList();
  }

  /// Inserts a new [JournalEntry] into SQLite.
  Future<void> insertJournalEntry(JournalEntry entry) async {
    final db = await database;
    await db.insert(
      tableJournalEntries,
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Permanently removes a [JournalEntry] matching [id].
  Future<void> deleteJournalEntry(String id) async {
    final db = await database;
    await db.delete(
      tableJournalEntries,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Closes the database connection and clears the cached reference.
  Future<void> close() async {
    final db = _database;
    _database = null;
    _openingFuture = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }

  /// Resets the singleton connection for isolated unit and widget tests.
  /// Defaults to an in-memory SQLite database so tests never touch disk,
  /// or accepts [customPath] for testing on-disk schema upgrades.
  @visibleForTesting
  Future<void> resetForTesting({
    bool inMemory = true,
    String? customPath,
  }) async {
    await close();
    _customPath = customPath ?? (inMemory ? inMemoryDatabasePath : null);
  }
}
