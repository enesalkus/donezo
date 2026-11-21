import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:donezo/main.dart';
import 'package:donezo/providers/checklist_provider.dart';
import 'package:donezo/providers/theme_provider.dart';
import 'package:donezo/screens/calming_center_screen.dart';
import 'package:donezo/services/database_helper.dart';
import 'package:donezo/widgets/sos_button.dart';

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

  Future<MindSafeApp> buildInitializedApp() async {
    final themeProvider = ThemeProvider();
    final checklistProvider = ChecklistProvider();
    await Future.wait([
      themeProvider.initialize(),
      checklistProvider.initialize(),
    ]);
    return MindSafeApp(
      themeProvider: themeProvider,
      checklistProvider: checklistProvider,
    );
  }

  testWidgets(
      'SOS button floats at bottom center aligned with Add Task FAB and navigates to Calming Center',
      (WidgetTester tester) async {
    await tester.pumpWidget(await buildInitializedApp());
    await tester.pumpAndSettle();

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.bottomNavigationBar, isNull);

    final sosFinder = find.byType(SosButton);
    final fabFinder = find.byType(FloatingActionButton);

    expect(sosFinder, findsOneWidget);
    expect(find.text('SOS'), findsOneWidget);
    expect(fabFinder, findsOneWidget);

    final sosRect = tester.getRect(sosFinder);
    final fabRect = tester.getRect(fabFinder);
    final scaffoldRect = tester.getRect(find.byType(Scaffold));

    // Confirm SOS button is horizontally centered and aligned vertically with the Add Task FAB.
    expect(sosRect.center.dx, closeTo(scaffoldRect.center.dx, 1.0));
    expect(sosRect.center.dy, closeTo(fabRect.center.dy, 2.0));

    // Confirm SOS button and Add Task FAB do not overlap.
    expect(sosRect.overlaps(fabRect), isFalse);

    // Tap SOS button to navigate to CalmingCenterScreen.
    await tester.tap(sosFinder);
    await tester.pumpAndSettle();

    expect(find.byType(CalmingCenterScreen), findsOneWidget);
    expect(find.text('Calming Center'), findsOneWidget);
    expect(find.text('Tap to Start'), findsOneWidget);

    // Navigate back cleanly and verify AnimationController disposes without error.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(CalmingCenterScreen), findsNothing);
    expect(find.byType(SosButton), findsOneWidget);
  });

  testWidgets(
      'CalmingCenterScreen waits for tap then cycles continuously through 4-4-4 phases',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CalmingCenterScreen(),
      ),
    );

    // Initial idle state: waits for user interaction.
    expect(find.text('Calming Center'), findsOneWidget);
    expect(find.text('Tap to Start'), findsOneWidget);
    expect(find.text('Breathe In'), findsNothing);

    // Even after time passes, it stays idle until tapped.
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Tap to Start'), findsOneWidget);

    // Tap the circle to begin Phase 1 (0s - 4s): Breathe In.
    await tester.tap(find.text('Tap to Start'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Breathe In'), findsOneWidget);

    // Tapping again while running should not pause or reset the cycle.
    await tester.tap(find.text('Breathe In'));
    await tester.pump();

    // Advance into Phase 2 (4s - 8s): Hold.
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Hold'), findsOneWidget);

    // Advance into Phase 3 (8s - 12s): Breathe Out.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Breathe Out'), findsOneWidget);

    // Advance past 12s -> Loops seamlessly back to Phase 1: Breathe In.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Breathe In'), findsOneWidget);
  });

  testWidgets('SOS button and Calming Center adapt cleanly to Dark theme',
      (WidgetTester tester) async {
    await tester.pumpWidget(await buildInitializedApp());
    await tester.pumpAndSettle();

    // Toggle to dark mode via AppBar theme button.
    await tester.tap(find.byTooltip('Switch to Dark Theme'));
    await tester.pumpAndSettle();

    expect(find.byType(SosButton), findsOneWidget);
    expect(find.text('SOS'), findsOneWidget);

    await tester.tap(find.byType(SosButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(CalmingCenterScreen), findsOneWidget);
    expect(find.text('Calming Center'), findsOneWidget);
  });
}
