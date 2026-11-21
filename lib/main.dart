import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'constants/app_constants.dart';
import 'providers/checklist_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize SQLite FFI for desktop platforms (Windows, Linux, macOS).
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  final themeProvider = ThemeProvider();
  final checklistProvider = ChecklistProvider();

  await Future.wait([
    themeProvider.initialize(),
    checklistProvider.initialize(),
  ]);

  runApp(
    MindSafeApp(
      themeProvider: themeProvider,
      checklistProvider: checklistProvider,
    ),
  );
}

/// Root widget of the application.
/// Sets up MultiProvider for MVVM state management and applies the dynamic MindSafe theme.
class MindSafeApp extends StatelessWidget {
  final ThemeProvider? themeProvider;
  final ChecklistProvider? checklistProvider;

  const MindSafeApp({
    super.key,
    this.themeProvider,
    this.checklistProvider,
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
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: themeProvider.lightTheme,
            darkTheme: themeProvider.darkTheme,
            themeMode: themeProvider.themeMode,
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}
