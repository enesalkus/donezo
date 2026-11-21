import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../services/preferences_service.dart';

/// Provider for managing the "MindSafe" Calming Teal theme.
/// Supports dynamic switching between Light and Dark modes and persists
/// the user's preference via [PreferencesService].
class ThemeProvider with ChangeNotifier {
  final PreferencesService _preferencesService;

  ThemeProvider({PreferencesService? preferencesService})
      : _preferencesService = preferencesService ?? PreferencesService.instance;

  ThemeMode _themeMode = ThemeMode.light;
  bool _isInitialized = false;
  Future<void>? _initFuture;

  ThemeMode get themeMode => _themeMode;

  bool get isDarkMode => _themeMode == ThemeMode.dark;

  bool get isInitialized => _isInitialized;

  /// Loads the persisted theme preference on startup.
  Future<void> initialize() {
    return _initFuture ??= _loadThemePreference();
  }

  Future<void> _loadThemePreference() async {
    final isDark = await _preferencesService.getIsDarkMode();
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    _isInitialized = true;
    notifyListeners();
  }

  /// Toggles between Light and Dark theme modes and persists the change.
  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    unawaited(_preferencesService.setIsDarkMode(isDarkMode));
  }

  /// Sets a specific [ThemeMode] and persists the change.
  void setThemeMode(ThemeMode mode) {
    if (_themeMode != mode) {
      _themeMode = mode;
      notifyListeners();
      unawaited(_preferencesService.setIsDarkMode(isDarkMode));
    }
  }

  // ---------------------------------------------------------------------------
  // MindSafe Light Theme
  // ---------------------------------------------------------------------------
  ThemeData get lightTheme {
    const colorScheme = ColorScheme.light(
      primary: AppConstants.primaryTeal,
      onPrimary: Colors.white,
      primaryContainer: AppConstants.pastelTeal,
      onPrimaryContainer: AppConstants.primaryTealDark,
      secondary: AppConstants.accentMint,
      onSecondary: Colors.white,
      surface: AppConstants.lightSurface,
      onSurface: AppConstants.lightTextPrimary,
      outline: AppConstants.lightBorder,
      outlineVariant: AppConstants.lightSurfaceSecondary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppConstants.lightBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppConstants.lightSurface,
        foregroundColor: AppConstants.lightTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          color: AppConstants.primaryTeal,
        ),
        iconTheme: IconThemeData(color: AppConstants.primaryTeal),
      ),
      cardTheme: CardThemeData(
        color: AppConstants.lightCardBackground,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppConstants.lightBorder, width: 1.2),
        ),
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppConstants.lightSurface,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppConstants.lightTextPrimary,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppConstants.primaryTeal,
        foregroundColor: Colors.white,
        elevation: 2,
        focusElevation: 4,
        hoverElevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppConstants.primaryTeal;
          }
          return Colors.transparent;
        }),
        side: const BorderSide(color: AppConstants.lightTextSecondary, width: 1.8),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppConstants.primaryTealDark,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // MindSafe Dark Theme
  // ---------------------------------------------------------------------------
  ThemeData get darkTheme {
    const colorScheme = ColorScheme.dark(
      primary: AppConstants.accentMint,
      onPrimary: AppConstants.darkBackground,
      primaryContainer: AppConstants.primaryTealDark,
      onPrimaryContainer: AppConstants.pastelTeal,
      secondary: AppConstants.softSage,
      onSecondary: AppConstants.darkBackground,
      surface: AppConstants.darkSurface,
      onSurface: AppConstants.darkTextPrimary,
      outline: AppConstants.darkBorder,
      outlineVariant: AppConstants.darkSurfaceSecondary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppConstants.darkBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppConstants.darkSurface,
        foregroundColor: AppConstants.darkTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          color: AppConstants.accentMint,
        ),
        iconTheme: IconThemeData(color: AppConstants.accentMint),
      ),
      cardTheme: CardThemeData(
        color: AppConstants.darkCardBackground,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppConstants.darkBorder, width: 1.2),
        ),
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppConstants.darkSurface,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppConstants.darkTextPrimary,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppConstants.accentMint,
        foregroundColor: AppConstants.darkBackground,
        elevation: 2,
        focusElevation: 4,
        hoverElevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppConstants.accentMint;
          }
          return Colors.transparent;
        }),
        checkColor: const WidgetStatePropertyAll(AppConstants.darkBackground),
        side: const BorderSide(color: AppConstants.darkTextSecondary, width: 1.8),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppConstants.darkSurfaceSecondary,
        contentTextStyle: const TextStyle(color: AppConstants.darkTextPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
