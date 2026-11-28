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
  static const String _keyHasCompletedOnboarding = 'has_completed_onboarding';
  static const String _keyIsHealingModeEnabled = 'is_healing_mode_enabled';
  static const String _keyHealingInitialDailyQuota =
      'healing_initial_daily_quota';
  static const String _keyHealingCurrentDailyQuota =
      'healing_current_daily_quota';
  static const String _keyHealingWeeklyDecrement = 'healing_weekly_decrement';
  static const String _keyHealingPhotosUsedToday = 'healing_photos_used_today';
  static const String _keyHealingLastQuotaDate = 'healing_last_quota_date';
  static const String _keyHealingWeekNumber = 'healing_week_number';
  static const String _keyHealingWeekStartDate = 'healing_week_start_date';
  static const String _keyHealingStreakDays = 'healing_streak_days';
  static const String _keyBestHealingStreakDays = 'best_healing_streak_days';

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

  /// Returns `true` if the user has already completed or skipped onboarding
  /// (defaults to `false`).
  Future<bool> get hasCompletedOnboarding async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyHasCompletedOnboarding) ?? false;
  }

  /// Persists whether the user has completed the first-launch onboarding flow.
  Future<void> setHasCompletedOnboarding(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyHasCompletedOnboarding, value);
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

  /// Returns the starting daily photo quota chosen when enabling Healing Mode.
  Future<int> getHealingInitialDailyQuota() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyHealingInitialDailyQuota) ?? 5;
  }

  /// Persists the starting daily photo quota.
  Future<void> setHealingInitialDailyQuota(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyHealingInitialDailyQuota, value);
  }

  /// Returns the active daily photo quota (steps down each week by weeklyDecrement).
  Future<int> getHealingCurrentDailyQuota() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyHealingCurrentDailyQuota) ?? 5;
  }

  /// Persists the active daily photo quota.
  Future<void> setHealingCurrentDailyQuota(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyHealingCurrentDailyQuota, value);
  }

  /// Returns the user-defined number of photos reduced from the daily quota each week.
  Future<int> getHealingWeeklyDecrement() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyHealingWeeklyDecrement) ?? 1;
  }

  /// Persists the user-defined weekly reduction amount.
  Future<void> setHealingWeeklyDecrement(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyHealingWeeklyDecrement, value);
  }

  /// Returns how many photos have been used on the current calendar day.
  Future<int> getHealingPhotosUsedToday() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyHealingPhotosUsedToday) ?? 0;
  }

  /// Persists how many photos have been used today.
  Future<void> setHealingPhotosUsedToday(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyHealingPhotosUsedToday, value);
  }

  /// Returns the ISO-8601 `YYYY-MM-DD` date string of the last tracked quota day.
  Future<String?> getHealingLastQuotaDate() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyHealingLastQuotaDate);
  }

  /// Persists (or clears when `null`) the ISO-8601 `YYYY-MM-DD` date string.
  Future<void> setHealingLastQuotaDate(String? value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value == null) {
      await prefs.remove(_keyHealingLastQuotaDate);
    } else {
      await prefs.setString(_keyHealingLastQuotaDate, value);
    }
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

  /// Returns consecutive calendar days in Healing Mode without resetting quota.
  Future<int> getHealingStreakDays() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyHealingStreakDays) ?? 0;
  }

  /// Persists the current non-punitive Healing Mode Trust Streak (in days).
  Future<void> setHealingStreakDays(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyHealingStreakDays, value);
  }

  /// Returns the highest Trust Streak achieved across all Healing Mode sessions.
  Future<int> getBestHealingStreakDays() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyBestHealingStreakDays) ?? 0;
  }

  /// Persists the all-time best Healing Mode Trust Streak (in days).
  Future<void> setBestHealingStreakDays(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyBestHealingStreakDays, value);
  }
}
