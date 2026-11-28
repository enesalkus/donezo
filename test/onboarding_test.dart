import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:donezo/main.dart';
import 'package:donezo/screens/home_screen.dart';
import 'package:donezo/screens/onboarding_screen.dart';
import 'package:donezo/services/database_helper.dart';
import 'package:donezo/services/preferences_service.dart';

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

  testWidgets(
      'shows Slide 1 on first launch, advances through slides, and completes via Get Started',
      (WidgetTester tester) async {
    await tester.pumpWidget(await createMindSafeApp());
    await tester.pumpAndSettle();

    // Slide 1 shown on first launch.
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
    expect(find.text('Check Once, Feel Sure'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    // Advance to Slide 2.
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Trust Your Memory Again'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    // Advance to Slide 3 (last slide: Skip is hidden, Next becomes Get Started).
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Instant Calm, Anytime'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);
    expect(find.text('Get Started'), findsOneWidget);

    // Tap Get Started -> persists completion flag and navigates to HomeScreen.
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(await PreferencesService.instance.hasCompletedOnboarding, isTrue);
  });

  testWidgets('tapping Skip marks onboarding complete and navigates to HomeScreen',
      (WidgetTester tester) async {
    await tester.pumpWidget(await createMindSafeApp());
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(await PreferencesService.instance.hasCompletedOnboarding, isTrue);
  });

  testWidgets('routes directly to HomeScreen when hasCompletedOnboarding is true',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'has_completed_onboarding': true,
    });

    await tester.pumpWidget(await createMindSafeApp());
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
  });
}
