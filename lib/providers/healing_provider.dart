import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../services/preferences_service.dart';

/// Provider managing Healing Mode with a daily photo quota and a user-defined
/// weekly step-down schedule. Persists all state cleanly via [PreferencesService]
/// so checklist logic stays decoupled and focused.
class HealingProvider with ChangeNotifier {
  final PreferencesService _preferencesService;

  HealingProvider({PreferencesService? preferencesService})
      : _preferencesService = preferencesService ?? PreferencesService.instance;

  bool _isEnabled = false;
  bool _isPausedForVacation = false;
  int _initialDailyQuota = 5;
  int _currentDailyQuota = 5;
  int _weeklyDecrement = 1;
  int _photosUsedToday = 0;
  int _weekNumber = 1;
  DateTime? _weekStartDate;
  String? _lastQuotaDate;
  int _healingStreakDays = 0;
  int _bestHealingStreakDays = 0;
  bool _isInitialized = false;
  Future<void>? _initFuture;
  Future<void> _pendingWrite = Future<void>.value();

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  bool get isEnabled => _isEnabled;

  /// Whether daily Healing Mode tracking and Trust Streak updates are currently
  /// paused because Vacation Mode is active.
  bool get isPausedForVacation => _isPausedForVacation;

  int get initialDailyQuota => _initialDailyQuota;

  int get currentDailyQuota => _currentDailyQuota;

  int get weeklyDecrement => _weeklyDecrement;

  int get photosUsedToday => _photosUsedToday;

  int get weekNumber => _weekNumber;

  DateTime? get weekStartDate => _weekStartDate;

  String? get lastQuotaDate => _lastQuotaDate;

  /// Consecutive calendar days in Healing Mode without resetting daily quota
  /// or disabling Healing Mode (non-punitive: skipping days still counts).
  int get healingStreakDays => _healingStreakDays;

  /// Longest Trust Streak achieved across all Healing Mode sessions.
  int get bestHealingStreakDays => _bestHealingStreakDays;

  bool get isInitialized => _isInitialized;

  /// Returns `true` if the user is allowed to capture a new photo right now.
  /// Always `true` when Healing Mode is inactive or paused for Vacation Mode.
  bool get canTakePhoto =>
      !_isEnabled ||
      _isPausedForVacation ||
      _photosUsedToday < _currentDailyQuota;

  /// Number of photos remaining for today (never negative).
  int get remainingPhotosToday =>
      math.max(0, _currentDailyQuota - _photosUsedToday);

  /// Normalized remaining daily photo ratio in `[0.0, 1.0]` for progress bars.
  double get remainingProgress => _currentDailyQuota <= 0
      ? 0.0
      : (remainingPhotosToday / _currentDailyQuota).clamp(0.0, 1.0);

  /// Exposes queued preference writes for deterministic unit tests.
  @visibleForTesting
  Future<void> get pendingWrites => _pendingWrite;

  // ---------------------------------------------------------------------------
  // Date Helpers
  // ---------------------------------------------------------------------------

  static String _formatCalendarDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  static DateTime _calendarDayOf(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  // ---------------------------------------------------------------------------
  // Lifecycle & Persistence
  // ---------------------------------------------------------------------------

  /// Loads persisted Healing Mode state on startup and evaluates daily/weekly rollovers.
  Future<void> initialize({DateTime? now}) {
    return _initFuture ??= _loadFromPreferences(now: now);
  }

  /// Reloads persisted Healing Mode state from [PreferencesService] and re-evaluates rollovers.
  Future<void> reload({DateTime? now}) {
    _initFuture = null;
    return initialize(now: now);
  }

  Future<void> _loadFromPreferences({DateTime? now}) async {
    _isEnabled = await _preferencesService.getIsHealingModeEnabled();
    _isPausedForVacation = await _preferencesService.getIsVacationMode();
    _initialDailyQuota = await _preferencesService.getHealingInitialDailyQuota();
    _currentDailyQuota = await _preferencesService.getHealingCurrentDailyQuota();
    _weeklyDecrement = await _preferencesService.getHealingWeeklyDecrement();
    _photosUsedToday = await _preferencesService.getHealingPhotosUsedToday();
    _weekNumber = await _preferencesService.getHealingWeekNumber();
    _lastQuotaDate = await _preferencesService.getHealingLastQuotaDate();
    _healingStreakDays = await _preferencesService.getHealingStreakDays();
    _bestHealingStreakDays =
        await _preferencesService.getBestHealingStreakDays();

    final startDateRaw = await _preferencesService.getHealingWeekStartDate();
    _weekStartDate =
        startDateRaw != null ? DateTime.tryParse(startDateRaw) : null;

    _isInitialized = true;

    final rolledOver = _applyRollovers(now: now);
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
    await _preferencesService.setHealingInitialDailyQuota(_initialDailyQuota);
    await _preferencesService.setHealingCurrentDailyQuota(_currentDailyQuota);
    await _preferencesService.setHealingWeeklyDecrement(_weeklyDecrement);
    await _preferencesService.setHealingPhotosUsedToday(_photosUsedToday);
    await _preferencesService.setHealingLastQuotaDate(_lastQuotaDate);
    await _preferencesService.setHealingWeekNumber(_weekNumber);
    await _preferencesService.setHealingWeekStartDate(
      _weekStartDate?.toIso8601String(),
    );
    await _preferencesService.setHealingStreakDays(_healingStreakDays);
    await _preferencesService.setBestHealingStreakDays(_bestHealingStreakDays);
  }

  Future<void> _persistRolloverState() async {
    await _preferencesService.setHealingPhotosUsedToday(_photosUsedToday);
    await _preferencesService.setHealingLastQuotaDate(_lastQuotaDate);
    await _preferencesService.setHealingWeekNumber(_weekNumber);
    await _preferencesService.setHealingCurrentDailyQuota(_currentDailyQuota);
    await _preferencesService.setHealingWeekStartDate(
      _weekStartDate?.toIso8601String(),
    );
    await _preferencesService.setHealingStreakDays(_healingStreakDays);
    await _preferencesService.setBestHealingStreakDays(_bestHealingStreakDays);
  }

  // ---------------------------------------------------------------------------
  // Actions & Daily / Weekly Rollover Algorithm
  // ---------------------------------------------------------------------------

  /// Activates Healing Mode starting at Week 1 with [initialDailyQuota] photos/day
  /// and a weekly reduction of [weeklyDecrement] photos/week.
  /// Initializes [healingStreakDays] to `0` while preserving [bestHealingStreakDays].
  void enableHealingMode({
    required int initialDailyQuota,
    int weeklyDecrement = 1,
    DateTime? now,
  }) {
    final sanitizedDailyQuota = math.max(0, initialDailyQuota);
    final sanitizedDecrement = math.max(1, weeklyDecrement);
    final startTime = now ?? DateTime.now();

    _isEnabled = true;
    _initialDailyQuota = sanitizedDailyQuota;
    _currentDailyQuota = sanitizedDailyQuota;
    _weeklyDecrement = sanitizedDecrement;
    _photosUsedToday = 0;
    _weekNumber = 1;
    _weekStartDate = startTime;
    _lastQuotaDate = _formatCalendarDate(startTime);
    _healingStreakDays = 0;

    notifyListeners();
    unawaited(_enqueueWrite(_persistAllState));
  }

  /// Evaluates both:
  /// 1. **Daily Reset & Non-Punitive Trust Streak:** If the calendar day
  ///    (`year, month, day`) has advanced past [lastQuotaDate] by `daysPassed > 0`,
  ///    resets [photosUsedToday] to `0`, updates [lastQuotaDate], increments
  ///    [healingStreakDays] by `daysPassed`, and updates [bestHealingStreakDays].
  /// 2. **Weekly Step-Down:** If 7+ days have passed since [weekStartDate], increments
  ///    [weekNumber] by `weeksElapsed`, reduces [currentDailyQuota] by
  ///    `weeksElapsed * weeklyDecrement` (clamped at `0`), and advances [weekStartDate].
  ///
  /// Returns `true` if any state changed.
  bool evaluateRollovers({DateTime? now}) {
    final changed = _applyRollovers(now: now);
    if (changed) {
      notifyListeners();
      unawaited(_enqueueWrite(_persistRolloverState));
    }
    return changed;
  }

  bool _applyRollovers({DateTime? now}) {
    if (!_isEnabled || _isPausedForVacation) {
      return false;
    }

    final referenceTime = now ?? DateTime.now();
    final todayDay = _calendarDayOf(referenceTime);
    final todayKey = _formatCalendarDate(referenceTime);
    bool changed = false;

    // 1. Daily calendar rollover + non-punitive Trust Streak increment
    if (_lastQuotaDate == null) {
      _lastQuotaDate = todayKey;
      changed = true;
    } else {
      final parsedLastDate = DateTime.tryParse(_lastQuotaDate!);
      if (parsedLastDate == null) {
        _photosUsedToday = 0;
        _lastQuotaDate = todayKey;
        changed = true;
      } else {
        final daysPassed =
            todayDay.difference(_calendarDayOf(parsedLastDate)).inDays;
        if (daysPassed > 0) {
          _photosUsedToday = 0;
          _lastQuotaDate = todayKey;
          _healingStreakDays += daysPassed;
          _bestHealingStreakDays = math.max(
            _bestHealingStreakDays,
            _healingStreakDays,
          );
          changed = true;
        }
      }
    }

    // 2. Weekly step-down rollover
    if (_weekStartDate != null) {
      final daysPassed =
          todayDay.difference(_calendarDayOf(_weekStartDate!)).inDays;
      if (daysPassed >= 7) {
        final weeksElapsed = daysPassed ~/ 7;
        _weekNumber += weeksElapsed;
        _currentDailyQuota = math.max(
          0,
          _currentDailyQuota - (weeksElapsed * _weeklyDecrement),
        );
        _weekStartDate = _weekStartDate!.add(Duration(days: weeksElapsed * 7));
        changed = true;
      }
    }

    return changed;
  }

  /// Pauses daily Healing Mode progression, quota tracking, and Trust Streak
  /// updates upon entering Vacation Mode. Discards today's in-progress photo
  /// usage while preserving all previous days' historical streak and week data.
  void pauseForVacation({DateTime? now}) {
    final todayKey = _formatCalendarDate(now ?? DateTime.now());
    _isPausedForVacation = true;
    _photosUsedToday = 0;
    if (_isEnabled) {
      _lastQuotaDate = todayKey;
    }
    notifyListeners();
    unawaited(
      _enqueueWrite(() async {
        await _preferencesService.setHealingPhotosUsedToday(0);
        if (_isEnabled) {
          await _preferencesService.setHealingLastQuotaDate(todayKey);
        }
      }),
    );
  }

  /// Resumes normal daily Healing Mode tracking upon exiting Vacation Mode.
  /// Shifts [weekStartDate] forward by the paused duration so vacation days do
  /// not break streaks or advance weekly quota step-downs while away.
  void resumeFromVacation({DateTime? now}) {
    final referenceTime = now ?? DateTime.now();
    final todayDay = _calendarDayOf(referenceTime);
    final todayKey = _formatCalendarDate(referenceTime);

    _isPausedForVacation = false;
    _photosUsedToday = 0;

    if (_isEnabled) {
      if (_lastQuotaDate != null && _weekStartDate != null) {
        final pausedDate = DateTime.tryParse(_lastQuotaDate!);
        if (pausedDate != null) {
          final pausedDays =
              todayDay.difference(_calendarDayOf(pausedDate)).inDays;
          if (pausedDays > 0) {
            _weekStartDate = _weekStartDate!.add(Duration(days: pausedDays));
          }
        }
      }
      _lastQuotaDate = todayKey;
    }

    notifyListeners();
    unawaited(
      _enqueueWrite(() async {
        await _preferencesService.setHealingPhotosUsedToday(0);
        if (_isEnabled) {
          await _preferencesService.setHealingLastQuotaDate(todayKey);
          await _preferencesService.setHealingWeekStartDate(
            _weekStartDate?.toIso8601String(),
          );
        }
      }),
    );
  }

  /// Increments today's photo usage counter when Healing Mode is active
  /// (and not paused for Vacation Mode) and updates [lastQuotaDate].
  void recordPhotoTaken({DateTime? now}) {
    if (!_isEnabled || _isPausedForVacation) return;

    final referenceTime = now ?? DateTime.now();
    final todayKey = _formatCalendarDate(referenceTime);

    _photosUsedToday += 1;
    _lastQuotaDate = todayKey;

    final updatedCount = _photosUsedToday;
    notifyListeners();
    unawaited(
      _enqueueWrite(() async {
        await _preferencesService.setHealingPhotosUsedToday(updatedCount);
        await _preferencesService.setHealingLastQuotaDate(todayKey);
      }),
    );
  }

  /// Resets today's photo usage counter and current Trust Streak back to `0`
  /// while preserving [bestHealingStreakDays].
  void resetTodayQuota({DateTime? now}) {
    final todayKey = _formatCalendarDate(now ?? DateTime.now());
    _photosUsedToday = 0;
    _lastQuotaDate = todayKey;
    _healingStreakDays = 0;
    notifyListeners();
    unawaited(
      _enqueueWrite(() async {
        await _preferencesService.setHealingPhotosUsedToday(0);
        await _preferencesService.setHealingLastQuotaDate(todayKey);
        await _preferencesService.setHealingStreakDays(0);
      }),
    );
  }

  /// Disables Healing Mode, resets current streak progress while preserving
  /// [bestHealingStreakDays], and persists the change.
  void disableHealingMode() {
    if (!_isEnabled) return;
    _isEnabled = false;
    _photosUsedToday = 0;
    _weekNumber = 1;
    _weekStartDate = null;
    _lastQuotaDate = null;
    _healingStreakDays = 0;
    notifyListeners();
    unawaited(_enqueueWrite(_persistAllState));
  }
}
