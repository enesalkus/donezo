import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/check_item.dart';
import '../services/database_helper.dart';
import '../services/preferences_service.dart';

/// Provider for managing home safety verification tasks.
/// Handles both standard Daily Routine and extended Vacation Mode tasks,
/// completion states, verification timestamps, list reset actions, and
/// offline-first persistence via [DatabaseHelper] and [PreferencesService].
class ChecklistProvider with ChangeNotifier {
  final DatabaseHelper _databaseHelper;
  final PreferencesService _preferencesService;

  ChecklistProvider({
    DatabaseHelper? databaseHelper,
    PreferencesService? preferencesService,
  })  : _databaseHelper = databaseHelper ?? DatabaseHelper.instance,
        _preferencesService = preferencesService ?? PreferencesService.instance;

  bool _isVacationMode = false;
  bool _isInitialized = false;
  Future<void>? _initFuture;
  Future<void> _pendingWrite = Future<void>.value();

  /// Active task list loaded from local SQLite storage.
  final List<CheckItem> _items = [];

  /// Evidence-informed OCD reassurance tasks seeded once on first launch.
  static const List<CheckItem> _defaultItems = [
    // --- Daily Routine Items ---
    CheckItem(
      id: 'daily_1',
      title: 'Lock the front door',
      isVacationItem: false,
    ),
    CheckItem(
      id: 'daily_2',
      title: 'Turn off the iron',
      isVacationItem: false,
    ),
    CheckItem(
      id: 'daily_3',
      title: 'Turn off the stove & oven',
      isVacationItem: false,
    ),
    CheckItem(
      id: 'daily_4',
      title: 'Close and latch all windows',
      isVacationItem: false,
    ),
    CheckItem(
      id: 'daily_5',
      title: 'Unplug hair straightener & curling iron',
      isVacationItem: false,
    ),
    CheckItem(
      id: 'daily_6',
      title: 'Ensure coffee maker is switched off',
      isVacationItem: false,
    ),

    // --- Vacation Mode Items ---
    CheckItem(
      id: 'vacation_1',
      title: 'Turn off the main water valve',
      isVacationItem: true,
    ),
    CheckItem(
      id: 'vacation_2',
      title: 'Unplug non-essential appliances',
      isVacationItem: true,
    ),
    CheckItem(
      id: 'vacation_3',
      title: 'Empty perishable food from refrigerator',
      isVacationItem: true,
    ),
    CheckItem(
      id: 'vacation_4',
      title: 'Lock all back and balcony doors',
      isVacationItem: true,
    ),
    CheckItem(
      id: 'vacation_5',
      title: 'Arm security alarm & home sensors',
      isVacationItem: true,
    ),
    CheckItem(
      id: 'vacation_6',
      title: 'Close blinds and secure curtains',
      isVacationItem: true,
    ),
  ];

  // ---------------------------------------------------------------------------
  // Lifecycle & Initialization
  // ---------------------------------------------------------------------------

  /// Whether persisted tasks and mode preference have finished loading.
  bool get isInitialized => _isInitialized;

  /// Exposes queued persistence operations for deterministic test assertions.
  @visibleForTesting
  Future<void> get pendingWrites => _pendingWrite;

  /// Loads saved mode preference and tasks from SQLite on startup.
  /// Seeds default tasks strictly on first launch so user deletions persist.
  Future<void> initialize() {
    return _initFuture ??= _loadFromStorage();
  }

  Future<void> _loadFromStorage() async {
    _isVacationMode = await _preferencesService.getIsVacationMode();
    final isFirstLaunch = await _preferencesService.getIsFirstLaunch();

    if (isFirstLaunch) {
      await _databaseHelper.insertItems(_defaultItems);
      await _preferencesService.setIsFirstLaunch(false);
    }

    final storedItems = await _databaseHelper.getAllItems();
    _items
      ..clear()
      ..addAll(storedItems);
    _isInitialized = true;
    notifyListeners();
  }

  /// Serializes persistence operations so rapid user edits stay ordered in SQLite.
  Future<void> _enqueueWrite(Future<void> Function() action) {
    final next = _pendingWrite.then((_) => action());
    _pendingWrite = next.catchError((_) {});
    return next;
  }

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  /// Whether Vacation Mode is currently selected.
  bool get isVacationMode => _isVacationMode;

  /// All checklist items in the repository.
  List<CheckItem> get allItems => List.unmodifiable(_items);

  /// Tasks filtered by the active mode (Daily Routine or Vacation Mode).
  List<CheckItem> get currentItems =>
      _items.where((item) => item.isVacationItem == _isVacationMode).toList();

  /// Total count of tasks in the currently active mode.
  int get totalCount => currentItems.length;

  /// Count of verified/completed tasks in the currently active mode.
  int get completedCount => currentItems.where((item) => item.isCompleted).length;

  /// Completion percentage in range 0.0 to 1.0.
  double get progress => totalCount == 0 ? 0.0 : completedCount / totalCount;

  /// True when every task in the current mode has been verified.
  bool get allCompleted => totalCount > 0 && completedCount == totalCount;

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  /// Switches active mode between Daily Routine and Vacation Mode.
  void setVacationMode(bool isVacation) {
    if (_isVacationMode != isVacation) {
      _isVacationMode = isVacation;
      notifyListeners();
      unawaited(
        _enqueueWrite(() => _preferencesService.setIsVacationMode(isVacation)),
      );
    }
  }

  /// Toggles between Daily Routine and Vacation Mode.
  void toggleVacationMode() {
    _isVacationMode = !_isVacationMode;
    final targetMode = _isVacationMode;
    notifyListeners();
    unawaited(
      _enqueueWrite(() => _preferencesService.setIsVacationMode(targetMode)),
    );
  }

  /// Marks a task completed or uncompleted.
  /// When marked completed, captures [completedAt] timestamp to provide reassurance.
  /// When unchecked, clears [completedAt].
  void toggleTask(String id) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index != -1) {
      final current = _items[index];
      final newStatus = !current.isCompleted;

      final updatedItem = current.copyWith(
        isCompleted: newStatus,
        completedAt: newStatus ? DateTime.now() : null,
        clearCompletedAt: !newStatus,
      );
      _items[index] = updatedItem;
      notifyListeners();
      unawaited(_enqueueWrite(() => _databaseHelper.updateItem(updatedItem)));
    }
  }

  /// Adds a new safety verification task.
  /// If [isVacationItem] is not explicitly provided, defaults to the active mode.
  void addTask({
    required String title,
    bool? isVacationItem,
  }) {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) return;

    final newItem = CheckItem(
      id: 'task_${DateTime.now().microsecondsSinceEpoch}',
      title: trimmedTitle,
      isVacationItem: isVacationItem ?? _isVacationMode,
      isCompleted: false,
    );

    _items.add(newItem);
    notifyListeners();
    unawaited(_enqueueWrite(() => _databaseHelper.insertItem(newItem)));
  }

  /// Deletes a task by its [id].
  void deleteTask(String id) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index != -1) {
      _items.removeAt(index);
      notifyListeners();
      unawaited(_enqueueWrite(() => _databaseHelper.deleteItem(id)));
    }
  }

  /// Resets all items in the currently active mode to uncompleted state.
  /// This allows the user to perform a fresh check session before leaving.
  void resetCurrentList() {
    final targetMode = _isVacationMode;
    for (int i = 0; i < _items.length; i++) {
      if (_items[i].isVacationItem == targetMode) {
        _items[i] = _items[i].copyWith(
          isCompleted: false,
          clearCompletedAt: true,
        );
      }
    }
    notifyListeners();
    unawaited(
      _enqueueWrite(
        () => _databaseHelper.resetItems(isVacationItem: targetMode),
      ),
    );
  }

  /// Resets all items across both modes (Daily and Vacation).
  void resetAllLists() {
    for (int i = 0; i < _items.length; i++) {
      _items[i] = _items[i].copyWith(
        isCompleted: false,
        clearCompletedAt: true,
      );
    }
    notifyListeners();
    unawaited(_enqueueWrite(() => _databaseHelper.resetItems()));
  }
}
