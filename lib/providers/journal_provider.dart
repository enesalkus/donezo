import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/journal_entry.dart';
import '../services/database_helper.dart';

/// Provider managing CBT Worry Journal entries backed by SQLite via [DatabaseHelper].
class JournalProvider with ChangeNotifier {
  final DatabaseHelper _databaseHelper;

  JournalProvider({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final List<JournalEntry> _entries = [];
  bool _isInitialized = false;
  Future<void>? _initFuture;
  Future<void> _pendingWrite = Future<void>.value();

  /// All saved journal entries ordered newest-first.
  List<JournalEntry> get entries => List.unmodifiable(_entries);

  /// Whether saved entries have finished loading from SQLite.
  bool get isInitialized => _isInitialized;

  /// Exposes queued persistence operations for deterministic tests.
  @visibleForTesting
  Future<void> get pendingWrites => _pendingWrite;

  /// Loads persisted Worry Journal entries from SQLite on startup.
  Future<void> initialize() {
    return _initFuture ??= _loadFromDatabase();
  }

  Future<void> _loadFromDatabase() async {
    final storedEntries = await _databaseHelper.getJournalEntries();
    _entries
      ..clear()
      ..addAll(storedEntries);
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> _enqueueWrite(Future<void> Function() action) {
    final next = _pendingWrite.then((_) => action());
    _pendingWrite = next.catchError((_) {});
    return next;
  }

  /// Creates and persists a new [JournalEntry].
  void addEntry({
    required String trigger,
    required String worry,
    required String reframe,
    required int anxietyBefore,
    required int anxietyAfter,
    DateTime? createdAt,
  }) {
    final trimmedTrigger = trigger.trim();
    final trimmedWorry = worry.trim();
    final trimmedReframe = reframe.trim();
    if (trimmedTrigger.isEmpty ||
        trimmedWorry.isEmpty ||
        trimmedReframe.isEmpty) {
      return;
    }

    final entry = JournalEntry(
      id: 'journal_${DateTime.now().microsecondsSinceEpoch}',
      trigger: trimmedTrigger,
      worry: trimmedWorry,
      reframe: trimmedReframe,
      anxietyBefore: anxietyBefore.clamp(1, 10),
      anxietyAfter: anxietyAfter.clamp(1, 10),
      createdAt: createdAt ?? DateTime.now(),
    );

    _entries.insert(0, entry);
    _entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notifyListeners();
    unawaited(_enqueueWrite(() => _databaseHelper.insertJournalEntry(entry)));
  }

  /// Deletes the journal entry matching [id] from memory and SQLite.
  void deleteEntry(String id) {
    final index = _entries.indexWhere((entry) => entry.id == id);
    if (index == -1) return;

    _entries.removeAt(index);
    notifyListeners();
    unawaited(_enqueueWrite(() => _databaseHelper.deleteJournalEntry(id)));
  }
}
