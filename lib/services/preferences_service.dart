import 'package:shared_preferences/shared_preferences.dart';

/// Lightweight key-value persistence service backed by [SharedPreferences].
/// Stores user preferences such as theme mode, active routine mode, and
/// whether first-launch seeding has been completed.
class PreferencesService {
  PreferencesService._internal();

  static final PreferencesService instance = PreferencesService._internal();

  factory PreferencesService() => instance;

  static const String _keyIsDarkMode = 'is_dark_mode';
  static const String _keyIsVacationMode = 'is_vacation_mode';
  static const String _keyIsFirstLaunch = 'is_first_launch';
  static const String _keyIsHealingModeEnabled = 'is_healing_mode_enabled';
  static const String _keyHealingInitialQuota = 'healing_initial_quota';
  static const String _keyHealingCurrentQuota = 'healing_current_quota';
  static const String _keyHealingPhotosUsed = 'healing_photos_used';
  static const String _keyHealingWeekNumber = 'healing_week_number';
  static const String _keyHealingWeekStartDate = 'healing_week_start_date';

  /// Returns `true` if Dark Mode was last selected (defaults to `false`).
  Future<bool> getIsDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsDarkMode) ?? false;
  }

  /// Persists the selected theme preference.
  Future<void> setIsDarkMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsDarkMode, value);
  }

  /// Returns `true` if Vacation Mode was last active (defaults to `false`).
  Future<bool> getIsVacationMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsVacationMode) ?? false;
  }

  /// Persists the active routine mode preference.
  Future<void> setIsVacationMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsVacationMode, value);
  }

  /// Returns `true` on the very first launch before default tasks are seeded.
  Future<bool> getIsFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsFirstLaunch) ?? true;
  }

  /// Updates the first-launch flag once initial seeding has completed.
  Future<void> setIsFirstLaunch(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsFirstLaunch, value);
  }

  // ---------------------------------------------------------------------------
  // Healing Mode Persistence
  // ---------------------------------------------------------------------------

  /// Returns `true` if Healing Mode is currently active (defaults to `false`).
  Future<bool> getIsHealingModeEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsHealingModeEnabled) ?? false;
  }

  /// Persists whether Healing Mode is enabled.
  Future<void> setIsHealingModeEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsHealingModeEnabled, value);
  }

  /// Returns the starting weekly photo quota chosen when enabling Healing Mode.
  Future<int> getHealingInitialQuota() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyHealingInitialQuota) ?? 7;
  }

  /// Persists the starting weekly photo quota.
  Future<void> setHealingInitialQuota(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyHealingInitialQuota, value);
  }

  /// Returns the active weekly photo quota (steps down by 1 each week).
  Future<int> getHealingCurrentQuota() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyHealingCurrentQuota) ?? 7;
  }

  /// Persists the active weekly photo quota.
  Future<void> setHealingCurrentQuota(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyHealingCurrentQuota, value);
  }

  /// Returns how many photos have been used in the current Healing Mode week.
  Future<int> getHealingPhotosUsed() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyHealingPhotosUsed) ?? 0;
  }

  /// Persists how many photos have been used in the current week.
  Future<void> setHealingPhotosUsed(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyHealingPhotosUsed, value);
  }

  /// Returns the current week number in Healing Mode (defaults to `1`).
  Future<int> getHealingWeekNumber() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyHealingWeekNumber) ?? 1;
  }

  /// Persists the current week number in Healing Mode.
  Future<void> setHealingWeekNumber(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyHealingWeekNumber, value);
  }

  /// Returns the ISO-8601 start date of the current Healing Mode week.
  Future<String?> getHealingWeekStartDate() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyHealingWeekStartDate);
  }

  /// Persists (or clears when `null`) the ISO-8601 week start date.
  Future<void> setHealingWeekStartDate(String? value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value == null) {
      await prefs.remove(_keyHealingWeekStartDate);
    } else {
      await prefs.setString(_keyHealingWeekStartDate, value);
    }
  }
}
