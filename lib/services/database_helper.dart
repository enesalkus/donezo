import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/check_item.dart';

/// Singleton service managing the local offline-first SQLite database.
/// Encapsulates all table schemas, migrations, and CRUD operations so
/// providers and UI layers remain completely free of raw SQL.
class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();

  factory DatabaseHelper() => instance;

  static const String _databaseName = 'donezo_tracker.db';
  static const int _databaseVersion = 1;
  static const String tableCheckItems = 'check_items';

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

  /// Creates the initial schema for version 1.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableCheckItems (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        isCompleted INTEGER NOT NULL,
        completedAt TEXT,
        isVacationItem INTEGER NOT NULL,
        photoPath TEXT,
        nfcTagId TEXT
      )
    ''');
  }

  /// Migration hook reserved for future schema updates
  /// (e.g., Worry Diary entries, Analytics logs, Verification attachments).
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Future schema migrations will be added here sequentially by version.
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

  /// Inserts multiple [CheckItem] records atomically using a batch.
  /// Used for seeding initial default tasks on first launch.
  Future<void> insertItems(List<CheckItem> items) async {
    if (items.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    for (final item in items) {
      batch.insert(
        tableCheckItems,
        item.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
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
  /// for either a specific routine mode ([isVacationItem]) or all items.
  Future<void> resetItems({bool? isVacationItem}) async {
    final db = await database;
    await db.update(
      tableCheckItems,
      <String, Object?>{
        'isCompleted': 0,
        'completedAt': null,
        'photoPath': null,
      },
      where: isVacationItem != null ? 'isVacationItem = ?' : null,
      whereArgs: isVacationItem != null ? [isVacationItem ? 1 : 0] : null,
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
  /// Defaults to an in-memory SQLite database so tests never touch disk.
  @visibleForTesting
  Future<void> resetForTesting({bool inMemory = true}) async {
    await close();
    _customPath = inMemory ? inMemoryDatabasePath : null;
  }
}
