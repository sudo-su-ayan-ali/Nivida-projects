import 'package:flutter_test/flutter_test.dart';
import 'package:shikshahub/main.dart';

void main() {
  testWidgets('ShikshaHubApp renders landing view', (WidgetTester tester) async {
    await tester.pumpWidget(const ShikshaHubApp());
    await tester.pump();

    expect(find.byType(ShikshaHubApp), findsOneWidget);
  });
}
