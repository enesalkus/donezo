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
}
