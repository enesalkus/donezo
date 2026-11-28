import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'constants/app_constants.dart';
import 'providers/checklist_provider.dart';
import 'providers/healing_provider.dart';
import 'providers/journal_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/preferences_service.dart';

/// Builds and initializes the root [MindSafeApp] with persisted state and
/// first-launch onboarding routing.
Future<MindSafeApp> createMindSafeApp({
  PreferencesService? preferencesService,
}) async {
  final prefs = preferencesService ?? PreferencesService.instance;
  final themeProvider = ThemeProvider(preferencesService: prefs);
  final checklistProvider = ChecklistProvider(preferencesService: prefs);
  final healingProvider = HealingProvider(preferencesService: prefs);
  final journalProvider = JournalProvider();

  final results = await Future.wait<Object?>([
    themeProvider.initialize(),
    checklistProvider.initialize(),
    healingProvider.initialize(),
    journalProvider.initialize(),
    prefs.hasCompletedOnboarding,
  ]);

  final hasCompletedOnboarding = results[4] as bool;

  return MindSafeApp(
    themeProvider: themeProvider,
    checklistProvider: checklistProvider,
    healingProvider: healingProvider,
    journalProvider: journalProvider,
    showOnboarding: !hasCompletedOnboarding,
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize SQLite FFI for desktop platforms (Windows, Linux, macOS).
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  runApp(await createMindSafeApp());
}

/// Root widget of the application.
/// Sets up MultiProvider for MVVM state management and applies the dynamic MindSafe theme.
class MindSafeApp extends StatelessWidget {
  final ThemeProvider? themeProvider;
  final ChecklistProvider? checklistProvider;
  final HealingProvider? healingProvider;
  final JournalProvider? journalProvider;
  final bool showOnboarding;

  const MindSafeApp({
    super.key,
    this.themeProvider,
    this.checklistProvider,
    this.healingProvider,
    this.journalProvider,
    this.showOnboarding = false,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        if (themeProvider != null)
          ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider!)
        else
          ChangeNotifierProvider<ThemeProvider>(
            create: (_) => ThemeProvider()..initialize(),
          ),
        if (checklistProvider != null)
          ChangeNotifierProvider<ChecklistProvider>.value(
            value: checklistProvider!,
          )
        else
          ChangeNotifierProvider<ChecklistProvider>(
            create: (_) => ChecklistProvider()..initialize(),
          ),
        if (healingProvider != null)
          ChangeNotifierProvider<HealingProvider>.value(
            value: healingProvider!,
          )
        else
          ChangeNotifierProvider<HealingProvider>(
            create: (_) => HealingProvider()..initialize(),
          ),
        if (journalProvider != null)
          ChangeNotifierProvider<JournalProvider>.value(
            value: journalProvider!,
          )
        else
          ChangeNotifierProvider<JournalProvider>(
            create: (_) => JournalProvider()..initialize(),
          ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: themeProvider.lightTheme,
            darkTheme: themeProvider.darkTheme,
            themeMode: themeProvider.themeMode,
            home: showOnboarding
                ? const OnboardingScreen()
                : const HomeScreen(),
          );
        },
      ),
    );
  }
}
