import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/check_item.dart';
import '../services/database_helper.dart';
import '../services/photo_service.dart';
import '../services/preferences_service.dart';

/// Provider for managing home safety verification tasks.
/// Handles both standard Daily Routine and extended Vacation Mode tasks,
/// completion states, verification timestamps, photo evidence, list reset actions,
/// and offline-first persistence via [DatabaseHelper], [PreferencesService],
/// and [PhotoService].
class ChecklistProvider with ChangeNotifier {
  final DatabaseHelper _databaseHelper;
  final PreferencesService _preferencesService;
  final PhotoService _photoService;
  final bool _enableAutoPhotoCleanup;

  ChecklistProvider({
    DatabaseHelper? databaseHelper,
    PreferencesService? preferencesService,
    PhotoService? photoService,
    bool enableAutoPhotoCleanup = true,
  })  : _databaseHelper = databaseHelper ?? DatabaseHelper.instance,
        _preferencesService = preferencesService ?? PreferencesService.instance,
        _photoService = photoService ?? PhotoService.instance,
        _enableAutoPhotoCleanup = enableAutoPhotoCleanup;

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
  Future<void> initialize({DateTime? now}) {
    return _initFuture ??= _loadFromStorage(now: now);
  }

  Future<void> _loadFromStorage({DateTime? now}) async {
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

    if (_enableAutoPhotoCleanup) {
      await cleanupExpiredPhotos(now: now);
    }

    _isInitialized = true;
    notifyListeners();
  }

  /// Removes photo evidence files older than the 48-hour retention window and
  /// clears `photoPath` in memory and SQLite atomically for any expired or
  /// missing photos using a single batched database write.
  ///
  /// Skipped automatically while Vacation Mode is active so trip reassurance
  /// photos remain available until the user exits Vacation Mode.
  Future<void> cleanupExpiredPhotos({DateTime? now}) async {
    if (_isVacationMode) return;

    final deletedPaths = await _photoService.deleteExpiredPhotos(now: now);
    final expiredItemIds = <String>[];

    for (int i = 0; i < _items.length; i++) {
      final item = _items[i];
      final photoPath = item.photoPath;
      if (photoPath == null) continue;

      final shouldClear = deletedPaths.contains(photoPath) ||
          await _photoService.isPhotoExpired(photoPath, now: now);

      if (shouldClear) {
        await _photoService.deletePhotoFile(photoPath);
        _items[i] = item.copyWith(clearPhotoPath: true);
        expiredItemIds.add(item.id);
      }
    }

    if (expiredItemIds.isNotEmpty) {
      await _databaseHelper.clearPhotoPaths(expiredItemIds);
      notifyListeners();
    }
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

  /// Transitions cleanly from Normal (Daily) Mode into Vacation Mode:
  /// clears all current task completions, NFC verification flags, and photo
  /// evidence files across the checklist, then persists `isVacationMode = true`.
  void enterVacationMode() {
    final photosToDelete = _clearAllCompletionsInMemory();
    _isVacationMode = true;
    notifyListeners();
    unawaited(
      _enqueueWrite(() async {
        await _databaseHelper.resetItems();
        for (final path in photosToDelete) {
          await _photoService.deletePhotoFile(path);
        }
        await _preferencesService.setIsVacationMode(true);
      }),
    );
  }

  /// Transitions cleanly from Vacation Mode back to Normal (Daily) Mode:
  /// clears all Vacation Mode task completions, NFC verification flags, and
  /// photo evidence files, then persists `isVacationMode = false`.
  void exitVacationMode() {
    final photosToDelete = _clearAllCompletionsInMemory();
    _isVacationMode = false;
    notifyListeners();
    unawaited(
      _enqueueWrite(() async {
        await _databaseHelper.resetItems();
        for (final path in photosToDelete) {
          await _photoService.deletePhotoFile(path);
        }
        await _preferencesService.setIsVacationMode(false);
      }),
    );
  }

  List<String> _clearAllCompletionsInMemory() {
    final photosToDelete = <String>[];
    for (int i = 0; i < _items.length; i++) {
      final photoPath = _items[i].photoPath;
      if (photoPath != null) {
        photosToDelete.add(photoPath);
      }
      _items[i] = _items[i].copyWith(
        isCompleted: false,
        clearCompletedAt: true,
        clearPhotoPath: true,
        verifiedByNfc: false,
      );
    }
    return photosToDelete;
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
  /// When unchecked, clears [completedAt] and resets [verifiedByNfc] to `false`.
  void toggleTask(String id) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index != -1) {
      final current = _items[index];
      final newStatus = !current.isCompleted;

      final updatedItem = current.copyWith(
        isCompleted: newStatus,
        completedAt: newStatus ? DateTime.now() : null,
        clearCompletedAt: !newStatus,
        verifiedByNfc: false,
      );
      _items[index] = updatedItem;
      notifyListeners();
      unawaited(_enqueueWrite(() => _databaseHelper.updateItem(updatedItem)));
    }
  }

  /// Links a physical NFC tag UID ([tagId]) to the checklist item matching [itemId].
  /// Ensures each physical tag maps cleanly to a single task.
  void linkNfcTag(String itemId, String tagId) {
    final normalizedTagId = tagId.trim().toUpperCase();
    if (normalizedTagId.isEmpty) return;

    final targetIndex = _items.indexWhere((item) => item.id == itemId);
    if (targetIndex == -1) return;

    final updatedItems = <CheckItem>[];

    // Unlink any other task previously linked to the same physical NFC tag.
    for (int i = 0; i < _items.length; i++) {
      if (i != targetIndex &&
          _items[i].nfcTagId?.toUpperCase() == normalizedTagId) {
        final unlinked = _items[i].copyWith(clearNfcTagId: true);
        _items[i] = unlinked;
        updatedItems.add(unlinked);
      }
    }

    final linked = _items[targetIndex].copyWith(nfcTagId: normalizedTagId);
    _items[targetIndex] = linked;
    updatedItems.add(linked);

    notifyListeners();
    unawaited(
      _enqueueWrite(() async {
        for (final item in updatedItems) {
          await _databaseHelper.updateItem(item);
        }
      }),
    );
  }

  /// Removes the linked NFC tag UID from the checklist item matching [itemId].
  void unlinkNfcTag(String itemId) {
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index == -1) return;

    final current = _items[index];
    if (current.nfcTagId == null) return;

    final updatedItem = current.copyWith(clearNfcTagId: true);
    _items[index] = updatedItem;
    notifyListeners();
    unawaited(_enqueueWrite(() => _databaseHelper.updateItem(updatedItem)));
  }

  /// Finds the checklist item linked to [tagId] and marks it verified via NFC
  /// (`isCompleted = true`, `verifiedByNfc = true`, `completedAt = DateTime.now()`)
  /// without requiring a photo or touching Healing Mode quotas.
  /// Returns the updated [CheckItem], or `null` if no task matches [tagId].
  CheckItem? verifyByNfcTag(String tagId) {
    final normalizedTagId = tagId.trim().toUpperCase();
    if (normalizedTagId.isEmpty) return null;

    final index = _items.indexWhere(
      (item) => item.nfcTagId?.toUpperCase() == normalizedTagId,
    );
    if (index == -1) return null;

    final updatedItem = _items[index].copyWith(
      isCompleted: true,
      completedAt: DateTime.now(),
      verifiedByNfc: true,
    );
    _items[index] = updatedItem;
    notifyListeners();
    unawaited(_enqueueWrite(() => _databaseHelper.updateItem(updatedItem)));
    return updatedItem;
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

  /// Opens the native camera via [PhotoService] and attaches the captured photo
  /// to the task identified by [id]. Returns `true` if a photo was saved.
  Future<bool> captureAndAttachPhoto(String id) async {
    final savedPath = await _photoService.captureAndSavePhoto(id);
    if (savedPath == null) {
      return false;
    }
    attachPhotoToTask(id, savedPath);
    return true;
  }

  /// Attaches a saved local [photoPath] to the task matching [id].
  /// Deletes any previously attached photo file, marks the task completed with
  /// a timestamp if not already completed, persists to SQLite, and notifies listeners.
  void attachPhotoToTask(String id, String photoPath) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) return;

    final current = _items[index];
    final oldPhotoPath = current.photoPath;

    final updatedItem = current.copyWith(
      photoPath: photoPath,
      isCompleted: true,
      completedAt: current.isCompleted && current.completedAt != null
          ? current.completedAt
          : DateTime.now(),
    );

    _items[index] = updatedItem;
    notifyListeners();

    unawaited(
      _enqueueWrite(() async {
        await _databaseHelper.updateItem(updatedItem);
        if (oldPhotoPath != null && oldPhotoPath != photoPath) {
          await _photoService.deletePhotoFile(oldPhotoPath);
        }
      }),
    );
  }

  /// Removes the attached photo evidence from the task matching [id],
  /// deletes the local file, clears `photoPath` in SQLite, and notifies listeners.
  void removePhotoFromTask(String id) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) return;

    final current = _items[index];
    final oldPhotoPath = current.photoPath;
    if (oldPhotoPath == null) return;

    final updatedItem = current.copyWith(clearPhotoPath: true);
    _items[index] = updatedItem;
    notifyListeners();

    unawaited(
      _enqueueWrite(() async {
        await _databaseHelper.updateItem(updatedItem);
        await _photoService.deletePhotoFile(oldPhotoPath);
      }),
    );
  }

  /// Deletes a task by its [id] and cleans up any associated photo evidence file.
  void deleteTask(String id) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index != -1) {
      final photoPath = _items[index].photoPath;
      _items.removeAt(index);
      notifyListeners();
      unawaited(
        _enqueueWrite(() async {
          await _databaseHelper.deleteItem(id);
          await _photoService.deletePhotoFile(photoPath);
        }),
      );
    }
  }

  /// Resets all items in the currently active mode to uncompleted state
  /// and removes any associated local photo evidence files.
  /// This allows the user to perform a fresh check session before leaving.
  void resetCurrentList() {
    final targetMode = _isVacationMode;
    final photosToDelete = <String>[];
    for (int i = 0; i < _items.length; i++) {
      if (_items[i].isVacationItem == targetMode) {
        final photoPath = _items[i].photoPath;
        if (photoPath != null) {
          photosToDelete.add(photoPath);
        }
        _items[i] = _items[i].copyWith(
          isCompleted: false,
          clearCompletedAt: true,
          clearPhotoPath: true,
          verifiedByNfc: false,
        );
      }
    }
    notifyListeners();
    unawaited(
      _enqueueWrite(() async {
        await _databaseHelper.resetItems(isVacationItem: targetMode);
        for (final path in photosToDelete) {
          await _photoService.deletePhotoFile(path);
        }
      }),
    );
  }

  /// Resets all items across both modes (Daily and Vacation)
  /// and removes any associated local photo evidence files.
  void resetAllLists() {
    final photosToDelete = <String>[];
    for (int i = 0; i < _items.length; i++) {
      final photoPath = _items[i].photoPath;
      if (photoPath != null) {
        photosToDelete.add(photoPath);
      }
      _items[i] = _items[i].copyWith(
        isCompleted: false,
        clearCompletedAt: true,
        clearPhotoPath: true,
        verifiedByNfc: false,
      );
    }
    notifyListeners();
    unawaited(
      _enqueueWrite(() async {
        await _databaseHelper.resetItems();
        for (final path in photosToDelete) {
          await _photoService.deletePhotoFile(path);
        }
      }),
    );
  }
}
