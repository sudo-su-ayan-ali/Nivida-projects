import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_app/app/theme/app_colors.dart';
import 'package:trip_planner_app/app/theme/app_theme.dart';
import 'package:trip_planner_app/core/widgets/app_button.dart';

void main() {
  group('AppTheme & Design Tokens Tests', () {
    test('AppColors contains valid brand hex values', () {
      expect(AppColors.saffronPrimary, const Color(0xFFD95D00));
      expect(AppColors.peacockTeal, const Color(0xFF0D7C85));
      expect(AppColors.marigoldSecondary, const Color(0xFFF59E0B));
      expect(AppColors.templeStoneSurface, const Color(0xFFF7F5F0));
    });

    test('YatraCustomColors extension has proper light and dark mappings', () {
      const light = YatraCustomColors.light;
      const dark = YatraCustomColors.dark;

      expect(light.saffronPrimary, AppColors.saffronPrimary);
      expect(dark.saffronPrimary, const Color(0xFFFF8533));

      // Test copyWith
      final copied = light.copyWith(saffronPrimary: Colors.red);
      expect(copied.saffronPrimary, Colors.red);
      expect(copied.marigoldSecondary, light.marigoldSecondary);

      // Test lerp
      final lerped = light.lerp(dark, 0.5);
      expect(lerped.saffronPrimary, isNotNull);
    });

    test('AppTheme light theme provides non-null Material 3 properties', () {
      final theme = AppTheme.lightTheme;
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.light);
      expect(theme.colorScheme.primary, AppColors.saffronPrimary);
      expect(theme.extension<YatraCustomColors>(), isNotNull);
    });

    testWidgets('AppButton enforces minimum 48dp accessible touch target', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(
              text: 'Click Me',
              height: 40.0, // Requested 40, must enforce minimum 48
              onPressed: () {},
            ),
          ),
        ),
      );

      final buttonFinder = find.byType(ElevatedButton);
      expect(buttonFinder, findsOneWidget);

      final buttonSize = tester.getSize(buttonFinder);
      expect(buttonSize.height, greaterThanOrEqualTo(48.0));
    });
  });
}
