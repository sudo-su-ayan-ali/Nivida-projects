import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/main.dart';
import 'package:shikshahub/screens/student/widget/checkpoint_quiz_dialog.dart';
import 'package:shikshahub/screens/super_admin/widget/organization_detail_screen.dart';
import 'package:shikshahub/screens/super_admin/widget/settings_section.dart';
import 'package:shikshahub/state/course_sesssion_store.dart';
import 'package:shikshahub/state/enrollment_state.dart';
import 'package:shikshahub/state/navigation_state.dart';

void main() {
  testWidgets('ShikshaHubApp renders landing view', (WidgetTester tester) async {
    await tester.pumpWidget(const ShikshaHubApp());
    await tester.pump();

    expect(find.byType(ShikshaHubApp), findsOneWidget);
  });

  testWidgets('NavigationStore switches cleanly between role dashboards', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ShikshaHubApp());
    await tester.pump();

    final context = tester.element(find.byType(Scaffold).first);
    final nav = context.read<NavigationStore>();

    for (final role in [
      RoleKey.student,
      RoleKey.coordinator,
      RoleKey.masterAdmin,
      RoleKey.superAdmin,
    ]) {
      nav.setRole(role);
      await tester.pumpAndSettle();
      expect(nav.activeRole, role);
    }
  });

  testWidgets('CourseSessionStore opens and closes player and checkout', (
    WidgetTester tester,
  ) async {
    final nav = NavigationStore();
    final enrollments = EnrollmentStore();
    final session = CourseSessionStore(
      navigation: nav,
      enrollments: enrollments,
    );

    session.openCoursePlayer('c1');
    expect(session.activeCourseId, 'c1');
    expect(nav.currentView, AppView.studentDashboard);

    session.closeCoursePlayer();
    expect(session.activeCourseId, isNull);

    session.openCheckout('c2');
    expect(session.checkoutCourseId, 'c2');

    session.completeCheckout();
    expect(session.checkoutCourseId, isNull);
    expect(enrollments.isEnrolled('c2'), isTrue);
  });

  testWidgets('CheckpointQuizDialog evaluates selected answer', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CheckpointQuizDialog(
            courseId: 'c1',
            lessonTitle: 'Newton Laws',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Check Answer'), findsOneWidget);
    await tester.tap(find.text('Acceleration doubles (F = m × a)'));
    await tester.pump();
    await tester.tap(find.text('Check Answer'));
    await tester.pump();

    expect(find.text('Continue Lesson'), findsOneWidget);
  });

  testWidgets('CoursePlayerScreen loads Algebra lessons instead of Physics', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ShikshaHubApp());
    await tester.pump();

    final context = tester.element(find.byType(Scaffold).first);
    context.read<CourseSessionStore>().openCoursePlayer('c4');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Quadratic Equations'), findsWidgets);
    expect(find.text("Newton's First Law"), findsNothing);
  });

  testWidgets('OrganizationDetailScreen renders full organization dashboard', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: OrganizationDetailScreen(
          tenant: tenants.first,
          revenueText: '₹4,20,000',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(tenants.first.orgName), findsWidgets);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Courses & Batches'), findsOneWidget);
    expect(find.text('Documents'), findsOneWidget);
    expect(find.text('Billing & Usage'), findsOneWidget);
  });

  testWidgets('Super Admin SettingsSection controls are interactive', (
    WidgetTester tester,
  ) async {
    String? lastMessage;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SettingsSection(
              onShowMessage: (msg, _) => lastMessage = msg,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Two-factor Authentication'));
    await tester.pump();
    expect(lastMessage, 'Two-factor Authentication enabled.');
    expect(find.text('Enabled'), findsOneWidget);

    await tester.tap(find.text('Change Password'));
    await tester.pumpAndSettle();
    expect(find.text('Update Password'), findsOneWidget);
  });
}
