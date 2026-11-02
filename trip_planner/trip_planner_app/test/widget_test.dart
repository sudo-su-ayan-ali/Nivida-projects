import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_app/app/app.dart';

void main() {
  testWidgets('BharatYatraApp builds and displays login screen initially', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: BharatYatraApp()));

    await tester.pumpAndSettle();

    // Verify Bharat Yatra title is rendered
    expect(find.text('Bharat Yatra'), findsWidgets);
    expect(find.text('Sign In with Mobile'), findsOneWidget);
    expect(find.text('+91'), findsOneWidget);
  });
}
