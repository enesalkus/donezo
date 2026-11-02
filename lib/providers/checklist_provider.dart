import 'package:flutter/foundation.dart';
import '../models/check_item.dart';

/// Provider for managing home safety verification tasks.
/// Handles both standard Daily Routine and extended Vacation Mode tasks,
/// completion states, verification timestamps, and list reset actions.
class ChecklistProvider with ChangeNotifier {
  bool _isVacationMode = false;

  /// In-memory task list initialized with evidence-informed OCD reassurance tasks.
  final List<CheckItem> _items = [
    // --- Daily Routine Items ---
    const CheckItem(
      id: 'daily_1',
      title: 'Lock the front door',
      isVacationItem: false,
    ),
    const CheckItem(
      id: 'daily_2',
      title: 'Turn off the iron',
      isVacationItem: false,
    ),
    const CheckItem(
      id: 'daily_3',
      title: 'Turn off the stove & oven',
      isVacationItem: false,
    ),
    const CheckItem(
      id: 'daily_4',
      title: 'Close and latch all windows',
      isVacationItem: false,
    ),
    const CheckItem(
      id: 'daily_5',
      title: 'Unplug hair straightener & curling iron',
      isVacationItem: false,
    ),
    const CheckItem(
      id: 'daily_6',
      title: 'Ensure coffee maker is switched off',
      isVacationItem: false,
    ),

    // --- Vacation Mode Items ---
    const CheckItem(
      id: 'vacation_1',
      title: 'Turn off the main water valve',
      isVacationItem: true,
    ),
    const CheckItem(
      id: 'vacation_2',
      title: 'Unplug non-essential appliances',
      isVacationItem: true,
    ),
    const CheckItem(
      id: 'vacation_3',
      title: 'Empty perishable food from refrigerator',
      isVacationItem: true,
    ),
    const CheckItem(
      id: 'vacation_4',
      title: 'Lock all back and balcony doors',
      isVacationItem: true,
    ),
    const CheckItem(
      id: 'vacation_5',
      title: 'Arm security alarm & home sensors',
      isVacationItem: true,
    ),
    const CheckItem(
      id: 'vacation_6',
      title: 'Close blinds and secure curtains',
      isVacationItem: true,
    ),
  ];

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
    }
  }

  /// Toggles between Daily Routine and Vacation Mode.
  void toggleVacationMode() {
    _isVacationMode = !_isVacationMode;
    notifyListeners();
  }

  /// Marks a task completed or uncompleted.
  /// When marked completed, captures [completedAt] timestamp to provide reassurance.
  /// When unchecked, clears [completedAt].
  void toggleTask(String id) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index != -1) {
      final current = _items[index];
      final newStatus = !current.isCompleted;

      _items[index] = current.copyWith(
        isCompleted: newStatus,
        completedAt: newStatus ? DateTime.now() : null,
        clearCompletedAt: !newStatus,
      );
      notifyListeners();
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
  }

  /// Deletes a task by its [id].
  void deleteTask(String id) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index != -1) {
      _items.removeAt(index);
      notifyListeners();
    }
  }

  /// Resets all items in the currently active mode to uncompleted state.
  /// This allows the user to perform a fresh check session before leaving.
  void resetCurrentList() {
    for (int i = 0; i < _items.length; i++) {
      if (_items[i].isVacationItem == _isVacationMode) {
        _items[i] = _items[i].copyWith(
          isCompleted: false,
          clearCompletedAt: true,
        );
      }
    }
    notifyListeners();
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
  }
}
