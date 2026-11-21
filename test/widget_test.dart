import 'package:flutter_test/flutter_test.dart';
import 'package:Donezo/main.dart';
import 'package:Donezo/constants/app_constants.dart';

void main() {
  testWidgets('MindSafe app smoke test and title verification',
      (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MindSafeApp());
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
