import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:Donezo/constants/app_constants.dart';
import 'package:Donezo/main.dart';
import 'package:Donezo/providers/checklist_provider.dart';
import 'package:Donezo/providers/theme_provider.dart';
import 'package:Donezo/services/database_helper.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseHelper.instance.resetForTesting();
  });

  tearDown(() async {
    await DatabaseHelper.instance.close();
  });

  testWidgets('MindSafe app smoke test and title verification',
      (WidgetTester tester) async {
    final themeProvider = ThemeProvider();
    final checklistProvider = ChecklistProvider();
    await Future.wait([
      themeProvider.initialize(),
      checklistProvider.initialize(),
    ]);

    // Build our app and trigger a frame.
    await tester.pumpWidget(
      MindSafeApp(
        themeProvider: themeProvider,
        checklistProvider: checklistProvider,
      ),
    );
    await tester.pumpAndSettle();

    // Verify that the AppConstants.appName appears in the AppBar.
    expect(find.text(AppConstants.appName), findsOneWidget);

    // Verify initial routine mode tabs exist.
    expect(find.text('Daily Routine'), findsWidgets);
    expect(find.text('Vacation Mode'), findsWidgets);

    // Verify sample default tasks are present.
    expect(find.text('Lock the front door'), findsOneWidget);
    expect(find.text('Turn off the iron'), findsOneWidget);
  });
}
