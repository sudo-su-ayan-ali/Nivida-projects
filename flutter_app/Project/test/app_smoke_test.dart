import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/main.dart';
import 'package:shikshahub/models/ai_3d_model.dart';
import 'package:shikshahub/screens/student/course_player_screen.dart';
import 'package:shikshahub/screens/student/student_dashboard.dart';
import 'package:shikshahub/screens/student/student_live_room_screen.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/services/realtime_sync_service.dart';
import 'package:shikshahub/screens/Register%20screen/Widgets/password_strength_checker.dart';
import 'package:shikshahub/screens/Register%20screen/login_sheet.dart';
import 'package:shikshahub/screens/admin/admin_screen.dart';
import 'package:shikshahub/screens/coordinator/coordinator_screen.dart';
import 'package:shikshahub/screens/landing/checkout_sheet.dart';
import 'package:shikshahub/screens/master_admin/master_admin_screen .dart';
import 'package:shikshahub/screens/master_admin/widgets/invite_coordinator_sheet.dart';
import 'package:shikshahub/screens/master_admin/widgets/master_coordinators_section.dart';
import 'package:shikshahub/screens/master_admin/widgets/master_courses_section.dart';
import 'package:shikshahub/screens/master_admin/widgets/master_settings_section.dart';
import 'package:shikshahub/screens/student/widget/checkpoint_quiz_dialog.dart';
import 'package:shikshahub/screens/super_admin/super_admin_screen.dart';
import 'package:shikshahub/screens/super_admin/widget/organization_detail_screen.dart';
import 'package:shikshahub/screens/super_admin/widget/settings_section.dart';
import 'package:shikshahub/state/course_sesssion_store.dart';
import 'package:shikshahub/state/enrollment_state.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/utils/file_picker_helper.dart';
import 'package:shikshahub/widgets/document_preview_dialog.dart';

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
      RoleKey.admin,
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

  test('buildCoordinatorInviteGmailUrl drafts complete Gmail compose URL', () {
    final url = buildCoordinatorInviteGmailUrl(
      fullName: 'Dr. Priya Menon',
      email: 'priya@greenfield.edu',
      phone: '+91 98765 43210',
      role: 'Coordinator',
      salary: '75,000',
    );
    final uri = Uri.parse(url);
    expect(uri.host, 'mail.google.com');
    expect(uri.queryParameters['view'], 'cm');
    expect(uri.queryParameters['fs'], '1');
    expect(uri.queryParameters['to'], 'priya@greenfield.edu');
    expect(uri.queryParameters['su'], 'Invitation to Join VRLearners as Coordinator');
    expect(uri.queryParameters['body'], contains('Dear Dr. Priya Menon,'));
    expect(uri.queryParameters['body'], contains('Compensation: ₹75,000'));
  });

  testWidgets('MasterCoursesSection supports Add Course and Manage dialogs', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    CourseType? filter;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (context, setState) => MasterCoursesSection(
                selectedFilter: filter,
                onFilterChanged: (next) => setState(() => filter = next),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add Course'), findsOneWidget);
    expect(find.text('Manage'), findsWidgets);

    await tester.tap(find.text('Add Course'));
    await tester.pumpAndSettle();
    expect(find.text('Add New Course'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Manage').first);
    await tester.pumpAndSettle();
    expect(find.text('Manage Course'), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);
  });

  testWidgets('MasterCoordinatorsSection supports profile dialog and payout', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    Coordinator? paidCoordinator;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MasterCoordinatorsSection(
              onInviteCoordinator: () {},
              onProcessPayout: (c) => paidCoordinator = c,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Invite Coordinator'), findsOneWidget);
    expect(find.text('View Profile'), findsWidgets);

    await tester.tap(find.text('View Profile').first);
    await tester.pumpAndSettle();
    expect(find.text('Save Changes'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    final processButtons = find.text('Process Payout');
    if (processButtons.evaluate().isNotEmpty) {
      await tester.ensureVisible(processButtons.first);
      await tester.pumpAndSettle();
      await tester.tap(processButtons.first);
      await tester.pumpAndSettle();
      expect(paidCoordinator?.payoutStatus, 'Paid');
    }
  });

  testWidgets('MasterSettingsSection validates, saves profile, and toggles', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MasterSettingsSection(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GreenField Institute'), findsOneWidget);
    expect(find.text('Enterprise'), findsOneWidget);

    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();
    expect(
      find.text('Saved settings for GreenField Institute (Enterprise plan).'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.byType(Switch).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(find.text('Email Notifications disabled.'), findsOneWidget);
  });

  testWidgets('CoordinatorScreen supports interactive workshops and help chat', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final app = NavigationStore();
    await tester.pumpWidget(
      MaterialApp(
        home: CoordinatorScreen(app: app),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Live Workshop'));
    await tester.pumpAndSettle();
    expect(find.text('Schedule Live'), findsOneWidget);
    await tester.tap(find.text('Schedule Live'));
    await tester.pumpAndSettle();
    expect(find.text('Schedule Live Workshop'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Quantum Doubt Session');
    await tester.tap(find.text('Schedule Workshop'));
    await tester.pumpAndSettle();
    expect(find.text('Quantum Doubt Session'), findsOneWidget);

    await tester.tap(find.text('Help & Chat'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Need help with payouts');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Need help with payouts'), findsOneWidget);
  });

  testWidgets('AdminScreen renders operations, staff, and batch controls', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final app = NavigationStore();
    await tester.pumpWidget(
      MaterialApp(
        home: AdminScreen(app: app),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin Operations Overview'), findsOneWidget);
    expect(find.text('Resolve'), findsWidgets);
    await tester.tap(find.text('Resolve').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Courses & Batches'));
    await tester.pumpAndSettle();
    expect(find.text('Pause Batch'), findsWidgets);
    await tester.tap(find.text('Pause Batch').first);
    await tester.pumpAndSettle();
    expect(find.text('Reopen Enrollment'), findsOneWidget);
  });

  testWidgets('CoordinatorScreen Courses tab opens detail, uploads, and navigates back', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final app = NavigationStore();
    await tester.pumpWidget(
      MaterialApp(
        home: CoordinatorScreen(app: app),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();
    expect(find.text('Your Courses'), findsOneWidget);

    await tester.tap(find.text(assignedCourses.first.title));
    await tester.pumpAndSettle();
    expect(find.text('Back to Courses'), findsOneWidget);

    await tester.tap(find.text('Upload Notes'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Kinematics Summary');
    await tester.tap(find.text('Upload'));
    await tester.pumpAndSettle();
    expect(find.text('Kinematics Summary'), findsOneWidget);

    await tester.ensureVisible(find.text('Upload Test File'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upload Test File'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Midterm Physics Paper.pdf');
    await tester.tap(find.text('Upload'));
    await tester.pumpAndSettle();
    expect(find.text('Midterm Physics Paper.pdf'), findsOneWidget);

    await tester.ensureVisible(find.text('Question Bank'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Question Bank'));
    await tester.pumpAndSettle();
    expect(find.text('Upload Question Bank'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Back to Courses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to Courses'));
    await tester.pumpAndSettle();
    expect(find.text('Your Courses'), findsOneWidget);
  });

  testWidgets('CoordinatorScreen Students tab filters and opens student detail', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final app = NavigationStore();
    await tester.pumpWidget(
      MaterialApp(
        home: CoordinatorScreen(app: app),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Students'));
    await tester.pumpAndSettle();
    expect(find.text('Student Progress'), findsOneWidget);

    final firstStudent = assignedCourses.first.students.first;
    await tester.ensureVisible(find.text(firstStudent.name).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(firstStudent.name).first);
    await tester.pumpAndSettle();
    expect(find.text('Send Reminder'), findsOneWidget);
    await tester.tap(find.text('Send Reminder'));
    await tester.pumpAndSettle();
    expect(find.text('Sent progress reminder to ${firstStudent.name}.'), findsOneWidget);
  });

  testWidgets('LiveWorkshopRoomScreen opens on Start Live Now and records session', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final app = NavigationStore();
    await tester.pumpWidget(
      MaterialApp(
        home: CoordinatorScreen(app: app),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Live Workshop'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Start Live Now').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Live Now').first);
    await tester.pumpAndSettle();

    expect(find.text('LIVE'), findsOneWidget);
    expect(find.text('Recording'), findsOneWidget);
    expect(find.text('SCENES'), findsOneWidget);
    expect(find.text('SOURCES'), findsOneWidget);
    expect(find.text('Share Screen'), findsOneWidget);

    await tester.tap(find.text('Share Screen'));
    await tester.pump();
    expect(find.text('You are sharing your screen'), findsOneWidget);

    await tester.tap(find.text('Mute'));
    await tester.pump();
    expect(find.text('Unmute'), findsOneWidget);

    await tester.tap(find.text('Pause Rec'));
    await tester.pump();
    expect(find.text('Rec Paused'), findsOneWidget);
    expect(find.text('Resume Rec'), findsOneWidget);

    await tester.tap(find.text('End Session'));
    await tester.pumpAndSettle();
    expect(find.textContaining('screen recording saved'), findsOneWidget);
  });

  testWidgets('CheckoutSheet processes Razorpay checkout and enrolls student', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final nav = NavigationStore();
    final enrollments = EnrollmentStore();
    final session = CourseSessionStore(
      navigation: nav,
      enrollments: enrollments,
    );
    final course = courses.first;
    session.openCheckout(course.id);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CheckoutSheet(
              courseId: course.id,
              app: nav,
              app2: session,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('UPI'), findsOneWidget);
    await tester.tap(find.text('Credit / Debit Card'));
    await tester.pump();

    await tester.ensureVisible(find.textContaining('& Enroll'));
    await tester.tap(find.textContaining('& Enroll'));
    await tester.pumpAndSettle();

    expect(enrollments.isEnrolled(course.id), isTrue);
  });

  testWidgets('LoginSheet enforces PasswordStrengthChecker on sign up', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final nav = NavigationStore();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: LoginSheet(app: nav, onClose: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();

    expect(find.byType(PasswordStrengthChecker), findsOneWidget);

    final passwordField = find.byType(TextFormField).last;
    await tester.enterText(passwordField, 'weak');
    await tester.pump();
    expect(find.text('Weak'), findsOneWidget);

    final createBtn = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Create Account'),
    );
    expect(createBtn.onPressed, isNull);

    await tester.enterText(passwordField, 'StrongPass@2026');
    await tester.pump();
    expect(find.text('Strong'), findsOneWidget);

    final enabledBtn = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Create Account'),
    );
    expect(enabledBtn.onPressed, isNotNull);
  });

  testWidgets('LandingScreen header/footer links work and RealtimeSyncService is active', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ShikshaHubApp());
    await tester.pumpAndSettle();

    final scaffoldCtx = tester.element(find.byType(Scaffold).first);
    expect(scaffoldCtx.read<RealtimeSyncService>(), isNotNull);
    expect(find.text('VRLearners'), findsWidgets);

    await tester.tap(find.text('Contact'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Privacy Policy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Privacy Policy'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Row Level Security'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('StudentDashboard shows live workshop and gates join on payment', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final nav = NavigationStore();
    final enrollments = EnrollmentStore();
    final session = CourseSessionStore(
      navigation: nav,
      enrollments: enrollments,
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: nav),
          ChangeNotifierProvider.value(value: enrollments),
          ChangeNotifierProvider.value(value: session),
          ChangeNotifierProvider(create: (_) => RealtimeSyncService()),
        ],
        child: MaterialApp(
          home: StudentDashboard(
            navigation: nav,
            enrollments: enrollments,
            session: session,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Upcoming Sessions'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Upcoming Sessions'), findsOneWidget);
    expect(find.text('Thermodynamics Live Workshop'), findsOneWidget);

    final payAndJoin = find.text('Pay & Join');
    if (payAndJoin.evaluate().isNotEmpty) {
      await tester.ensureVisible(payAndJoin.first);
      await tester.pumpAndSettle();
      await tester.tap(payAndJoin.first);
      await tester.pump();
      expect(session.checkoutCourseId, isNotNull);

      session.completeCheckout();
      await tester.pumpAndSettle();
      expect(find.text('Join'), findsWidgets);
    }
  });

  testWidgets('StudentLiveRoomScreen renders live stream stage and chat', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: StudentLiveRoomScreen(
          title: 'Thermodynamics Live Workshop',
          studentName: 'Ayan Ali',
          studentId: 'stu-1',
          meetingUrl: 'https://vrlearners.live/room/demo',
        ),
      ),
    );
    await tester.pump();

    expect(find.text('LIVE CLASS'), findsOneWidget);
    expect(find.text('Thermodynamics Live Workshop'), findsOneWidget);
    expect(find.text('Live Class Chat'), findsOneWidget);
    expect(find.text('Reconnect'), findsOneWidget);
    expect(find.text('Teacher Audio On'), findsOneWidget);

    await tester.tap(find.text('Teacher Audio On'));
    await tester.pump();
    expect(find.text('Unmute Teacher'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Hello maam!');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();
    expect(find.text('Hello maam!'), findsOneWidget);
  });

  testWidgets('Leaving LiveWorkshopRoomScreen clears live status for dashboard',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final nav = NavigationStore();
    await tester.pumpWidget(
      MaterialApp(
        home: CoordinatorScreen(app: nav),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Live Workshop'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Start Live Now').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Live Now').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Start Live Now'), findsWidgets);
  });

  testWidgets('Google Drive resource link shared by coordinator appears for students',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    expect(
      PersistenceRepository.toDriveDirectDownloadUrl(
        'https://drive.google.com/file/d/abc123XYZ/view?usp=sharing',
      ),
      'https://drive.google.com/uc?export=download&id=abc123XYZ',
    );

    final nav = NavigationStore();
    await tester.pumpWidget(
      MaterialApp(
        home: CoordinatorScreen(app: nav),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(assignedCourses.first.title));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.text('Share Google Drive Link (Notes / Video / PDF)'),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Share Google Drive Link (Notes / Video / PDF)'),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Title (e.g. Chapter 3 Notes PDF)'),
      'Gravitation Drive Notes',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Google Drive / External Link'),
      'https://drive.google.com/file/d/abc123XYZ/view',
    );
    await tester.tap(find.text('Share Link'));
    await tester.pumpAndSettle();
    expect(find.text('Gravitation Drive Notes'), findsOneWidget);
    expect(find.text('Google Drive'), findsOneWidget);

    final enrollments = EnrollmentStore();
    final session = CourseSessionStore(navigation: nav, enrollments: enrollments);
    session.openCoursePlayer('c1');
    await tester.pumpWidget(
      MaterialApp(
        home: CoursePlayerScreen(app: nav, app2: session, app3: enrollments),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Resources'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Gravitation Drive Notes'), findsOneWidget);
    expect(
      find.text('Google Drive · Click to view / download'),
      findsWidgets,
    );
  });

  testWidgets('Coordinator generates & publishes 3D model and Student interacts step-by-step',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 950));
    addTearDown(() {
      PersistenceRepository.course3dModels.clear();
      tester.binding.setSurfaceSize(null);
    });

    PersistenceRepository.course3dModels.clear();

    final nav = NavigationStore();
    await tester.pumpWidget(
      MaterialApp(
        home: CoordinatorScreen(app: nav),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(assignedCourses.first.title));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('AI 3D Interactive Model Generator'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(
        TextField,
        'Describe a topic to animate in 3D (e.g., Electromagnetic induction with magnet, coil, flux lines & current step by step)...',
      ),
      'Electromagnetic induction with magnet and coil',
    );
    await tester.tap(find.text('Generate 3D Model'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('3D INTERACTIVE'), findsOneWidget);
    expect(find.text("Electromagnetic Induction (Faraday's Law)"), findsOneWidget);
    expect(find.text('Publish to Students'), findsOneWidget);

    await tester.ensureVisible(find.text('Publish to Students'));
    await tester.pump();
    await tester.tap(find.text('Publish to Students'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Published 3D Models (1)'), findsOneWidget);

    // Verify Student sees it in CoursePlayerScreen and can step through
    final enrollments = EnrollmentStore();
    final session = CourseSessionStore(navigation: nav, enrollments: enrollments);
    session.openCoursePlayer('c1');
    await tester.pumpWidget(
      MaterialApp(
        home: CoursePlayerScreen(app: nav, app2: session, app3: enrollments),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('3D Lab (1)'), findsOneWidget);
    await tester.tap(find.text('3D Lab (1)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('3D INTERACTIVE'), findsOneWidget);
    expect(find.text('1. Stationary Magnet — Zero Flux Change'), findsOneWidget);

    await tester.ensureVisible(find.text('Next Step'));
    await tester.pump();
    await tester.tap(find.text('Next Step'));
    await tester.pump();

    expect(find.text('2. Magnet Enters Coil — Increasing Flux'), findsOneWidget);
  });

  test('buildWebOAuthRedirectUrl preserves origin and path without query params', () {
    expect(
      buildWebOAuthRedirectUrl(Uri.parse('http://localhost:8080/?code=abc&state=xyz')),
      'http://localhost:8080/',
    );
    expect(
      buildWebOAuthRedirectUrl(Uri.parse('http://10.95.75.150:8080')),
      'http://10.95.75.150:8080/',
    );
    expect(
      buildWebOAuthRedirectUrl(Uri.parse('https://demo.ngrok-free.dev/app/#/home')),
      'https://demo.ngrok-free.dev/app/',
    );
  });

  test('PickedFileResult routes small docs to server and media/large files to Drive', () {
    const smallPdf = PickedFileResult(
      name: 'kinematics_notes.pdf',
      sizeLabel: '1.2 MB',
      sizeBytes: 1200 * 1024,
      extension: 'pdf',
    );
    expect(smallPdf.isImageOrVideo, isFalse);
    expect(smallPdf.shouldUseGoogleDrive, isFalse);
    expect(smallPdf.mimeType, 'application/pdf');

    const videoFile = PickedFileResult(
      name: 'lab_demo.mp4',
      sizeLabel: '4.5 MB',
      sizeBytes: 4500 * 1024,
      extension: 'mp4',
    );
    expect(videoFile.isImageOrVideo, isTrue);
    expect(videoFile.shouldUseGoogleDrive, isTrue);

    const photoFile = PickedFileResult(
      name: 'circuit_diagram.png',
      sizeLabel: '800 KB',
      sizeBytes: 800 * 1024,
      extension: 'png',
    );
    expect(photoFile.isImageOrVideo, isTrue);
    expect(photoFile.shouldUseGoogleDrive, isTrue);

    const hugePdf = PickedFileResult(
      name: 'full_textbook.pdf',
      sizeLabel: '15.0 MB',
      sizeBytes: kMaxServerDocumentBytes + 1,
      extension: 'pdf',
    );
    expect(hugePdf.isImageOrVideo, isFalse);
    expect(hugePdf.shouldUseGoogleDrive, isTrue);
  });

  testWidgets(
    'Coordinator course updates, server docs, and 3D lab appear and download for students',
    (WidgetTester tester) async {
      PersistenceRepository.localUploadedMaterials.clear();
      PersistenceRepository.localTestSeries.clear();
      PersistenceRepository.course3dModels.clear();
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() {
        PersistenceRepository.localUploadedMaterials.clear();
        PersistenceRepository.localTestSeries.clear();
        PersistenceRepository.course3dModels.clear();
        tester.binding.setSurfaceSize(null);
      });

      final repo = PersistenceRepository();
      final docBytes = Uint8List.fromList('Gauss Law Summary'.codeUnits);

      await repo.saveCourseMaterial(
        courseIdOrTitle: 'c1',
        courseTitle: 'Physics Mechanics & Waves',
        material: CourseMaterial(
          id: 'mat-srv-1',
          title: 'Gauss Law Notes.pdf',
          type: 'notes',
          size: '0.1 MB',
          uploadedOn: 'Today',
          downloads: 0,
          storagePath: 'tenant-1/c1/gauss_law_notes.pdf',
          mimeType: 'application/pdf',
          sizeBytes: docBytes.length,
        ),
      );
      await repo.upsertTestSeries(
        courseId: 'c1',
        courseTitle: 'Physics Mechanics & Waves',
        item: const TestSeriesInfo(
          id: 'test-srv-1',
          title: 'Electrostatics Practice Paper.pdf',
          questions: 20,
          duration: '45 min',
          scheduledOn: 'Available Now',
          attempts: 0,
          avgScore: 0,
          status: 'live',
          storagePath: 'tenant-1/c1/electrostatics_paper.pdf',
        ),
      );
      await repo.saveAi3dModel(
        courseTitle: 'Physics Mechanics & Waves',
        model: Ai3dModel.fromPrompt(
          id: '3d-phy-1',
          courseCode: 'c1',
          prompt: 'Electromagnetic induction Faraday coil and moving magnet',
        ),
      );

      final nav = NavigationStore();
      final enrollments = EnrollmentStore();
      final session = CourseSessionStore(
        navigation: nav,
        enrollments: enrollments,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: nav),
            ChangeNotifierProvider.value(value: enrollments),
            ChangeNotifierProvider.value(value: session),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: StudentDashboard(
                navigation: nav,
                enrollments: enrollments,
                session: session,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('1 3D Interactive Model'), findsOneWidget);

      final dashScroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Interactive 3D Lab'),
        300,
        scrollable: dashScroll,
      );
      await tester.pumpAndSettle();
      expect(find.text('Interactive 3D Lab'), findsOneWidget);
      expect(find.text("Electromagnetic Induction (Faraday's Law)"), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Gauss Law Notes.pdf'),
        300,
        scrollable: dashScroll,
      );
      await tester.pumpAndSettle();
      expect(find.text('Gauss Law Notes.pdf'), findsOneWidget);

      await tester.ensureVisible(find.text('Gauss Law Notes.pdf'));
      await tester.pump();
      await tester.tap(find.text('Gauss Law Notes.pdf'));
      await tester.pumpAndSettle();

      expect(find.text('View'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      session.openCoursePlayer('c1');
      await tester.pumpWidget(
        MaterialApp(
          home: CoursePlayerScreen(app: nav, app2: session, app3: enrollments),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Open 3D Lab (1)'), findsOneWidget);
      expect(find.text('3D Lab (1)'), findsOneWidget);

      await tester.tap(find.text('Resources'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Gauss Law Notes.pdf'), findsOneWidget);
      expect(find.byTooltip('View'), findsWidgets);
      expect(find.byTooltip('Download'), findsWidgets);

      final resourcesScroll = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(
        find.text('Electrostatics Practice Paper.pdf'),
        200,
        scrollable: resourcesScroll,
      );
      await tester.pump();
      expect(find.text('Electrostatics Practice Paper.pdf'), findsOneWidget);

      await tester.tap(find.text('Open 3D Lab (1)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('1. Stationary Magnet — Zero Flux Change'), findsOneWidget);
    },
  );

  testWidgets(
    'Redesigned StudentDashboard main tabs filter and switch cleanly on desktop',
    (WidgetTester tester) async {
      PersistenceRepository.localUploadedMaterials.clear();
      PersistenceRepository.localTestSeries.clear();
      PersistenceRepository.course3dModels.clear();
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() {
        PersistenceRepository.localUploadedMaterials.clear();
        PersistenceRepository.localTestSeries.clear();
        PersistenceRepository.course3dModels.clear();
        tester.binding.setSurfaceSize(null);
      });

      final repo = PersistenceRepository();
      await repo.saveCourseMaterial(
        courseIdOrTitle: 'c1',
        courseTitle: 'Newtonian Mechanics in Motion',
        material: const CourseMaterial(
          id: 'mat-srv-2',
          title: 'Wave Optics Sheet.pdf',
          type: 'pdf',
          size: '0.4 MB',
          uploadedOn: 'Today',
          downloads: 0,
          storagePath: 'tenant-1/c1/wave_optics.pdf',
          mimeType: 'application/pdf',
          sizeBytes: 400000,
        ),
      );
      await repo.saveCourseMaterial(
        courseIdOrTitle: 'c1',
        courseTitle: 'Newtonian Mechanics in Motion',
        material: const CourseMaterial(
          id: 'mat-drv-2',
          title: 'Magnetism Demo Video',
          type: 'video',
          size: 'Google Drive',
          uploadedOn: 'Today',
          downloads: 0,
          externalUrl: 'https://drive.google.com/file/d/demo123/view',
        ),
      );
      await repo.saveAi3dModel(
        courseTitle: 'Newtonian Mechanics in Motion',
        model: Ai3dModel.fromPrompt(
          id: '3d-phy-2',
          courseCode: 'c1',
          prompt: 'Electromagnetic induction Faraday coil and moving magnet',
        ),
      );

      final nav = NavigationStore();
      final enrollments = EnrollmentStore();
      final session = CourseSessionStore(
        navigation: nav,
        enrollments: enrollments,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: nav),
            ChangeNotifierProvider.value(value: enrollments),
            ChangeNotifierProvider.value(value: session),
          ],
          child: MaterialApp(
            home: StudentDashboard(
              navigation: nav,
              enrollments: enrollments,
              session: session,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Learning · Overview'), findsOneWidget);
      expect(find.text('COURSE MASTERY'), findsOneWidget);
      expect(find.text('Resume Learning'), findsOneWidget);
      expect(find.text('3D Lab Models'), findsOneWidget);

      await tester.tap(find.text('My Courses').last);
      await tester.pumpAndSettle();
      expect(find.text('My Learning · My Courses'), findsOneWidget);
      expect(find.text('Your Enrolled Courses (3)'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(
          TextField,
          'Search courses by title, subject, or instructor...',
        ),
        'Newtonian',
      );
      await tester.pumpAndSettle();
      expect(find.text('Your Enrolled Courses (1)'), findsOneWidget);

      await tester.tap(find.text('Resources').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Server Docs'));
      await tester.pumpAndSettle();
      expect(find.text('Wave Optics Sheet.pdf'), findsOneWidget);
      expect(find.text('Magnetism Demo Video'), findsNothing);

      await tester.tap(find.text('Google Drive'));
      await tester.pumpAndSettle();
      expect(find.text('Magnetism Demo Video'), findsOneWidget);
      expect(find.text('Wave Optics Sheet.pdf'), findsNothing);

      await tester.tap(find.text('Live & Tests').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Remind').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remind').first);
      await tester.pumpAndSettle();
      expect(find.text('Set ✓'), findsOneWidget);

      await tester.tap(find.text('3D Lab').last);
      await tester.pumpAndSettle();
      expect(find.text('Interactive 3D Lab (1)'), findsOneWidget);

      await tester.tap(find.text('Interact →'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('1. Stationary Magnet — Zero Flux Change'), findsOneWidget);
    },
  );

  testWidgets(
    'Redesigned StudentDashboard renders responsive mobile NavigationBar cleanly',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final nav = NavigationStore();
      final enrollments = EnrollmentStore();
      final session = CourseSessionStore(
        navigation: nav,
        enrollments: enrollments,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: nav),
            ChangeNotifierProvider.value(value: enrollments),
            ChangeNotifierProvider.value(value: session),
          ],
          child: MaterialApp(
            home: StudentDashboard(
              navigation: nav,
              enrollments: enrollments,
              session: session,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Docs'), findsOneWidget);

      await tester.tap(find.text('Docs'));
      await tester.pumpAndSettle();
      expect(find.text('Server Docs'), findsOneWidget);
    },
  );

  test('PersistenceRepository preserves document extensions and MIME types', () {
    expect(
      PersistenceRepository.resolveDownloadFileName(
        'Chapter 1 Notes',
        mimeType: 'application/pdf',
      ),
      'Chapter 1 Notes.pdf',
    );
    expect(
      PersistenceRepository.resolveDownloadFileName(
        'Closing Log',
        storagePath: 'tenant-1/ac1/1798608982_day_closing.txt',
      ),
      'Closing Log.txt',
    );
    expect(
      PersistenceRepository.resolveDownloadFileName(
        'admit_card.pdf',
        mimeType: 'application/pdf',
      ),
      'admit_card.pdf',
    );
    expect(
      PersistenceRepository.resolveMimeType(
        const CourseMaterial(
          id: 'm-txt',
          title: 'notes.txt',
          type: 'notes',
          size: '1 KB',
          uploadedOn: 'Today',
          downloads: 0,
        ),
      ),
      'text/plain',
    );
  });

  testWidgets(
    'DocumentPreviewDialog shows honest error for unattached files and Drive actions',
    (WidgetTester tester) async {
      const legacyMat = CourseMaterial(
        id: 'legacy-1',
        title: 'Old Lecture.pdf',
        type: 'pdf',
        size: '2.0 MB',
        uploadedOn: 'Today',
        downloads: 0,
      );
      final missingRes =
          await PersistenceRepository().accessMaterial(legacyMat, download: true);
      expect(missingRes.ok, isFalse);
      expect(missingRes.message, contains('No file is attached on the server'));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DocumentPreviewDialog(material: legacyMat),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Document Unavailable'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      const driveMat = CourseMaterial(
        id: 'drv-1',
        title: 'Optics Notes',
        type: 'pdf',
        size: 'Google Drive',
        uploadedOn: 'Today',
        downloads: 0,
        externalUrl: 'https://drive.google.com/file/d/abc123/view',
      );
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DocumentPreviewDialog(material: driveMat),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Open on Google Drive'), findsOneWidget);
      expect(find.text('Open in Tab'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);
    },
  );

  testWidgets(
    'Interactive3DViewer fits cleanly inside CoursePlayerScreen on 360px mobile',
    (WidgetTester tester) async {
      PersistenceRepository.course3dModels.clear();
      await tester.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() {
        PersistenceRepository.course3dModels.clear();
        tester.binding.setSurfaceSize(null);
      });

      final repo = PersistenceRepository();
      await repo.saveAi3dModel(
        courseTitle: 'Newtonian Mechanics in Motion',
        model: Ai3dModel.fromPrompt(
          id: '3d-mobile-1',
          courseCode: 'c1',
          prompt: 'Electromagnetic induction Faraday coil and moving magnet',
        ),
      );

      final nav = NavigationStore();
      final enrollments = EnrollmentStore();
      final session = CourseSessionStore(
        navigation: nav,
        enrollments: enrollments,
      );
      session.openCoursePlayer('c1', model3dId: '3d-mobile-1');

      await tester.pumpWidget(
        MaterialApp(
          home: CoursePlayerScreen(app: nav, app2: session, app3: enrollments),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('3D INTERACTIVE'), findsOneWidget);
      expect(find.text('Drag to rotate • Pinch to zoom'), findsOneWidget);
      expect(find.text('Prev Step'), findsOneWidget);
      expect(find.text('Auto Walkthrough'), findsOneWidget);
      expect(find.text('Next Step'), findsOneWidget);

      await tester.ensureVisible(find.text('Next Step'));
      await tester.pump();
      await tester.tap(find.text('Next Step'));
      await tester.pump();
      expect(find.text('2. Magnet Enters Coil — Increasing Flux'), findsOneWidget);
    },
  );

  testWidgets(
    'Master Admin can open Add Coordinator Login and enforce strong password',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Center(
                child: ElevatedButton(
                  onPressed: () => showInviteCoordinatorModal(
                    ctx,
                    onSent: () {},
                  ),
                  child: const Text('Open Add Modal'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Add Modal'));
      await tester.pumpAndSettle();

      expect(find.text('Add Coordinator & Login'), findsOneWidget);
      expect(find.text('Login Password'), findsOneWidget);
      expect(find.text('Password Strength'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'e.g., Dr. Priya Menon'),
        'Dr. Kavita Rao',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'priya@greenfield.edu'),
        'kavita@greenfield.edu',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Set strong initial password'),
        'weak',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Re-enter login password'),
        'weak',
      );
      await tester.ensureVisible(find.text('Create Coordinator Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create Coordinator Login'));
      await tester.pumpAndSettle();

      expect(
        find.text('Password must satisfy all strength requirements below.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Set strong initial password'),
        'StrongPass@123',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Re-enter login password'),
        'StrongPass@123',
      );
      await tester.ensureVisible(find.text('Create Coordinator Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create Coordinator Login'));
      await tester.pumpAndSettle();

      expect(
        find.text('Sign in as Master Admin to manage coordinator logins.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Master Admin Edit Password dialog validates strength and match',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MasterCoordinatorsSection(
                onInviteCoordinator: () {},
                onProcessPayout: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit Password'), findsWidgets);
      await tester.tap(find.text('Edit Password').first);
      await tester.pumpAndSettle();

      expect(find.text('Edit Coordinator Password'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'New Password'),
        'StrongPass@123',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Confirm Password'),
        'Different@123',
      );
      await tester.tap(find.text('Update Password'));
      await tester.pumpAndSettle();
      expect(find.text('Passwords do not match.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Confirm Password'),
        'StrongPass@123',
      );
      await tester.tap(find.text('Update Password'));
      await tester.pumpAndSettle();
      expect(
        find.text('Sign in as Master Admin to manage coordinator logins.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Redesigned CoordinatorScreen switches across all 6 desktop tabs without overflow',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final nav = NavigationStore();
      await tester.pumpWidget(
        MaterialApp(
          home: CoordinatorScreen(app: nav),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Welcome back, Dr. Ananya'), findsOneWidget);
      expect(find.text('Cohort Pulse'), findsOneWidget);
      expect(find.text('Course Mastery'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Courses'));
      await tester.pumpAndSettle();
      expect(find.text('Your Courses'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Students'));
      await tester.pumpAndSettle();
      expect(find.text('Student Progress'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Payout'));
      await tester.pumpAndSettle();
      expect(find.text('CURRENT MONTH SALARY'), findsOneWidget);
      expect(find.text('Payout History'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Live Workshop'));
      await tester.pumpAndSettle();
      expect(find.text('Live Workshops'), findsOneWidget);
      await tester.tap(find.text('Upcoming'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Help & Chat'));
      await tester.pumpAndSettle();
      expect(find.text('Support Team'), findsOneWidget);
      expect(find.text('Frequently Asked Questions'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Redesigned CoordinatorScreen renders mobile navigation bar and drawer cleanly',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final nav = NavigationStore();
      await tester.pumpWidget(
        MaterialApp(
          home: CoordinatorScreen(app: nav),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Welcome back, Dr. Ananya'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Courses'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your Courses'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Students'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Student Progress'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Payout'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('CURRENT MONTH SALARY'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Live'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Live Workshops'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.text('Help & Chat'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Support Team'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Redesigned AdminScreen switches across all 4 desktop tabs and filters without overflow',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() {
        PersistenceRepository.pausedCourseIds.clear();
        tester.binding.setSurfaceSize(null);
      });

      final nav = NavigationStore();
      await tester.pumpWidget(
        MaterialApp(
          home: AdminScreen(app: nav),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Admin Operations Overview'), findsOneWidget);
      expect(find.text('Ops Readiness'), findsOneWidget);
      expect(find.text('Organization Pulse'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Coordinators & Staff'));
      await tester.pumpAndSettle();
      expect(find.text('Search staff by name or email...'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(ChoiceChip, 'On Leave'),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Courses & Batches'));
      await tester.pumpAndSettle();
      expect(find.text('Enrollment Open'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(ChoiceChip, 'Paused'),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Operations'));
      await tester.pumpAndSettle();
      expect(find.text('Operations Queue'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(ChoiceChip, 'Pending'),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Redesigned AdminScreen renders mobile navigation bar and drawer cleanly',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() {
        PersistenceRepository.pausedCourseIds.clear();
        tester.binding.setSurfaceSize(null);
      });

      final nav = NavigationStore();
      await tester.pumpWidget(
        MaterialApp(
          home: AdminScreen(app: nav),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Admin Operations Overview'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Staff'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Search staff by name or email...'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Courses'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Enrollment Open'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Ops'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Operations Queue'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.text('Overview'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Admin Operations Overview'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Redesigned MasterAdminScreen switches across all 6 desktop tabs without overflow',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final nav = NavigationStore();
      await tester.pumpWidget(
        MaterialApp(
          home: MasterAdminScreen(app: nav),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Master Admin Command Center'), findsOneWidget);
      expect(find.text('Org Snapshot'), findsOneWidget);
      expect(find.text('Platform Revenue'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Courses'));
      await tester.pumpAndSettle();
      expect(find.text('All Courses'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Animation'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Coordinators'));
      await tester.pumpAndSettle();
      expect(find.text('Invite Coordinator'), findsOneWidget);
      expect(find.text('Edit Password'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Analytics'));
      await tester.pumpAndSettle();
      expect(find.text('Revenue by Source'), findsOneWidget);
      expect(find.text('Expenses Breakdown'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Organization Profile'), findsOneWidget);
      expect(find.text('Preferences'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Help'));
      await tester.pumpAndSettle();
      expect(find.text('Help & Support'), findsOneWidget);
      expect(find.text('Frequently Asked Questions'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Redesigned MasterAdminScreen renders mobile navigation bar and drawer cleanly',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final nav = NavigationStore();
      await tester.pumpWidget(
        MaterialApp(
          home: MasterAdminScreen(app: nav),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Master Admin Command Center'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Courses'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('All Courses'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Team'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Invite Coordinator'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Stats'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Revenue by Source'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Settings'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Organization Profile'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.text('Help'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Help & Support'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Redesigned SuperAdminScreen switches across all 5 desktop tabs without overflow',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final nav = NavigationStore();
      await tester.pumpWidget(
        MaterialApp(
          home: SuperAdminScreen(app: nav),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Platform Overview'), findsOneWidget);
      expect(find.text('Onboarding Rate'), findsOneWidget);
      expect(find.text('Platform Revenue'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Master Admins'));
      await tester.pumpAndSettle();
      expect(find.text('Search organization or owner...'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Approved'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Analytics'));
      await tester.pumpAndSettle();
      expect(find.text('Revenue Breakdown'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Approvals'));
      await tester.pumpAndSettle();
      expect(find.text('All Requests'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Pending'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Platform Profile'), findsOneWidget);
      expect(find.text('Platform Configuration'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Redesigned SuperAdminScreen renders mobile navigation bar and drawer cleanly',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final nav = NavigationStore();
      await tester.pumpWidget(
        MaterialApp(
          home: SuperAdminScreen(app: nav),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Platform Overview'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Orgs'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Search organization or owner...'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Stats'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Revenue Breakdown'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Queue'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('All Requests'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.text('Settings'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Platform Profile'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
