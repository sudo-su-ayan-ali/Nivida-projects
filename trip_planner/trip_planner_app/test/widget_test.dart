import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_app/app/app.dart';

void main() {
  testWidgets(
    'BharatYatraApp builds and displays Google sign-in screen initially',
    (WidgetTester tester) async {
      await tester.pumpWidget(const ProviderScope(child: BharatYatraApp()));

      await tester.pumpAndSettle();

      // Verify Bharat Yatra brand and Google Sign-In button
      expect(find.text('Bharat Yatra'), findsWidgets);
      expect(find.text('Welcome to Bharat Yatra'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
    },
  );
}
