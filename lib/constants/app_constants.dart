import 'package:flutter/material.dart';

/// Central application configuration and constants.
/// Change [appName] here to update the application name across the entire project.
class AppConstants {
  AppConstants._();

  /// Application Name - used in main.dart, app bars, dialogs, etc.
  static const String appName = 'Donezo';

  // ---------------------------------------------------------------------------
  // MindSafe Calming Teal Palette (Color Tokens)
  // Specially curated to reduce sensory overload, anxiety, and visual tension.
  // ---------------------------------------------------------------------------

  // Primary soothing teal tones
  static const Color primaryTeal = Color(0xFF0D6B68);
  static const Color primaryTealLight = Color(0xFF148884);
  static const Color primaryTealDark = Color(0xFF094E4C);

  // Calming accents
  static const Color accentMint = Color(0xFF3EA89F);
  static const Color softSage = Color(0xFF80CBC4);
  static const Color pastelTeal = Color(0xFFE0F2F1);
  static const Color sereneGreen =
      Color(0xFF2E7D32); // Grounded green for confirmed safety

  // Light Theme Palette
  static const Color lightBackground = Color(0xFFF3F7F6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceSecondary = Color(0xFFE8F1F0);
  static const Color lightCardBackground = Color(0xFFFFFFFF);
  static const Color lightTextPrimary = Color(0xFF18302E);
  static const Color lightTextSecondary = Color(0xFF536E6C);
  static const Color lightBorder = Color(0xFFDAE5E3);
  static const Color lightCompletedCard = Color(0xFFEDF7F6);

  // Dark Theme Palette
  static const Color darkBackground = Color(0xFF0F1B1A);
  static const Color darkSurface = Color(0xFF172927);
  static const Color darkSurfaceSecondary = Color(0xFF1F3533);
  static const Color darkCardBackground = Color(0xFF1C3130);
  static const Color darkTextPrimary = Color(0xFFE6F2F0);
  static const Color darkTextSecondary = Color(0xFF8BA5A2);
  static const Color darkBorder = Color(0xFF243E3B);
  static const Color darkCompletedCard = Color(0xFF152C2A);

  // SOS / Panic Support Calming Alert Palette (Soft Warm Coral-Rose)
  // Visually distinct for immediate access without feeling harsh or alarming.
  static const Color sosLightBackground = Color(0xFFC2524B);
  static const Color sosLightForeground = Color(0xFFFFFFFF);
  static const Color sosLightBorder = Color(0xFFE7A9A4);
  static const Color sosDarkBackground = Color(0xFFE07A73);
  static const Color sosDarkForeground = Color(0xFF0F1B1A);
  static const Color sosDarkBorder = Color(0xFFF2ACA7);

  // UI Strings
  static const String dailyRoutineTitle = 'Daily Routine';
  static const String vacationModeTitle = 'Vacation Mode';
  static const String resetDialogTitle = 'Reset Routine Checklist?';
  static const String resetDialogContent =
      'This will uncheck all items for your current session so you can do a fresh, mindful check before leaving.';
}
