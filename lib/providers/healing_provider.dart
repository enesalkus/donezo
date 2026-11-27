import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../services/preferences_service.dart';

/// Provider managing Healing Mode and the weekly photo quota step-down algorithm.
/// Persists all state cleanly via [PreferencesService] so checklist logic stays
/// decoupled and focused.
class HealingProvider with ChangeNotifier {
  final PreferencesService _preferencesService;

  HealingProvider({PreferencesService? preferencesService})
      : _preferencesService = preferencesService ?? PreferencesService.instance;

  bool _isEnabled = false;
  int _initialQuota = 7;
  int _currentQuota = 7;
  int _photosUsed = 0;
  int _weekNumber = 1;
  DateTime? _weekStartDate;
  bool _isInitialized = false;
  Future<void>? _initFuture;
  Future<void> _pendingWrite = Future<void>.value();

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  bool get isEnabled => _isEnabled;

  int get initialQuota => _initialQuota;

  int get currentQuota => _currentQuota;

  int get photosUsed => _photosUsed;

  int get weekNumber => _weekNumber;

  DateTime? get weekStartDate => _weekStartDate;

  bool get isInitialized => _isInitialized;

  /// Returns `true` if the user is allowed to capture a new photo right now.
  bool get canTakePhoto => !_isEnabled || _photosUsed < _currentQuota;

  /// Number of photos remaining for the current week (never negative).
  int get remainingPhotos => math.max(0, _currentQuota - _photosUsed);

  /// Normalized remaining photo ratio in `[0.0, 1.0]` for progress indicators.
  double get remainingProgress => _currentQuota <= 0
      ? 0.0
      : (remainingPhotos / _currentQuota).clamp(0.0, 1.0);

  /// Exposes queued preference writes for deterministic unit tests.
  @visibleForTesting
  Future<void> get pendingWrites => _pendingWrite;

  // ---------------------------------------------------------------------------
  // Lifecycle & Persistence
  // ---------------------------------------------------------------------------

  /// Loads persisted Healing Mode state on startup and evaluates any elapsed weeks.
  Future<void> initialize({DateTime? now}) {
    return _initFuture ??= _loadFromPreferences(now: now);
  }

  Future<void> _loadFromPreferences({DateTime? now}) async {
    _isEnabled = await _preferencesService.getIsHealingModeEnabled();
    _initialQuota = await _preferencesService.getHealingInitialQuota();
    _currentQuota = await _preferencesService.getHealingCurrentQuota();
    _photosUsed = await _preferencesService.getHealingPhotosUsed();
    _weekNumber = await _preferencesService.getHealingWeekNumber();

    final startDateRaw = await _preferencesService.getHealingWeekStartDate();
    _weekStartDate =
        startDateRaw != null ? DateTime.tryParse(startDateRaw) : null;

    _isInitialized = true;

    final rolledOver = _applyWeeklyRollover(now: now);
    if (rolledOver) {
      await _persistRolloverState();
    }

    notifyListeners();
  }

  Future<void> _enqueueWrite(Future<void> Function() action) {
    final next = _pendingWrite.then((_) => action());
    _pendingWrite = next.catchError((_) {});
    return next;
  }

  Future<void> _persistAllState() async {
    await _preferencesService.setIsHealingModeEnabled(_isEnabled);
    await _preferencesService.setHealingInitialQuota(_initialQuota);
    await _preferencesService.setHealingCurrentQuota(_currentQuota);
    await _preferencesService.setHealingPhotosUsed(_photosUsed);
    await _preferencesService.setHealingWeekNumber(_weekNumber);
    await _preferencesService.setHealingWeekStartDate(
      _weekStartDate?.toIso8601String(),
    );
  }

  Future<void> _persistRolloverState() async {
    await _preferencesService.setHealingWeekNumber(_weekNumber);
    await _preferencesService.setHealingCurrentQuota(_currentQuota);
    await _preferencesService.setHealingPhotosUsed(_photosUsed);
    await _preferencesService.setHealingWeekStartDate(
      _weekStartDate?.toIso8601String(),
    );
  }

  // ---------------------------------------------------------------------------
  // Actions & Step-Down Algorithm
  // ---------------------------------------------------------------------------

  /// Activates Healing Mode starting at Week 1 with [initialQuota] photos/week.
  void enableHealingMode(int initialQuota, {DateTime? now}) {
    final sanitizedQuota = math.max(0, initialQuota);
    _isEnabled = true;
    _initialQuota = sanitizedQuota;
    _currentQuota = sanitizedQuota;
    _photosUsed = 0;
    _weekNumber = 1;
    _weekStartDate = now ?? DateTime.now();
    notifyListeners();
    unawaited(_enqueueWrite(_persistAllState));
  }

  /// Evaluates whether one or more full 7-day weeks have elapsed since [weekStartDate].
  /// Steps down [currentQuota] by 1 per elapsed week (clamped at 0), resets
  /// [photosUsed] to 0, advances [weekStartDate], and persists the updated state.
  /// Returns `true` if a rollover occurred.
  bool evaluateWeeklyRollover({DateTime? now}) {
    final rolledOver = _applyWeeklyRollover(now: now);
    if (rolledOver) {
      notifyListeners();
      unawaited(_enqueueWrite(_persistRolloverState));
    }
    return rolledOver;
  }

  bool _applyWeeklyRollover({DateTime? now}) {
    if (!_isEnabled || _weekStartDate == null) {
      return false;
    }

    final referenceTime = now ?? DateTime.now();
    final daysPassed = referenceTime.difference(_weekStartDate!).inDays;
    if (daysPassed < 7) {
      return false;
    }

    final weeksElapsed = daysPassed ~/ 7;
    _weekNumber += weeksElapsed;
    _currentQuota = math.max(0, _currentQuota - weeksElapsed);
    _photosUsed = 0;
    _weekStartDate = _weekStartDate!.add(Duration(days: weeksElapsed * 7));
    return true;
  }

  /// Increments the weekly photo usage counter when Healing Mode is active.
  void recordPhotoTaken() {
    if (!_isEnabled) return;
    _photosUsed += 1;
    final updatedCount = _photosUsed;
    notifyListeners();
    unawaited(
      _enqueueWrite(
        () => _preferencesService.setHealingPhotosUsed(updatedCount),
      ),
    );
  }

  /// Resets the current week's photo usage back to 0 without changing the week or quota.
  void resetCurrentQuota() {
    _photosUsed = 0;
    notifyListeners();
    unawaited(
      _enqueueWrite(() => _preferencesService.setHealingPhotosUsed(0)),
    );
  }

  /// Disables Healing Mode and persists the updated status.
  void disableHealingMode() {
    if (!_isEnabled) return;
    _isEnabled = false;
    notifyListeners();
    unawaited(
      _enqueueWrite(() => _preferencesService.setIsHealingModeEnabled(false)),
    );
  }
}
