import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/state/course_sesssion_store.dart';
import 'package:shikshahub/state/enrollment_state.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'screens/Register screen/login_sheet.dart';
import 'package:shikshahub/screens/landing/checkout_sheet.dart';
import 'package:shikshahub/screens/super_admin/super_admin_screen.dart';
import 'package:shikshahub/screens/master_admin/master_admin_screen .dart';
import 'screens/student/student_dashboard.dart';
import 'package:shikshahub/screens/landing/landing_screen.dart';
import 'package:shikshahub/screens/coordinator/coordinator_screen.dart';



import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: 'Credential.env');
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    publishableKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );

  runApp(const ShikshaHubApp());
}

class ShikshaHubApp extends StatelessWidget {
  const ShikshaHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => NavigationStore()),
        ChangeNotifierProvider(create: (_) => EnrollmentStore()),
        ChangeNotifierProxyProvider2<NavigationStore, EnrollmentStore,
            CourseSessionStore>(
          create: (context) => CourseSessionStore(
            navigation: context.read<NavigationStore>(),
            enrollments: context.read<EnrollmentStore>(),
          ),
          update: (_, navigation, enrollments, previous) =>
              previous ??
              CourseSessionStore(
                navigation: navigation,
                enrollments: enrollments,
              ),
        ),
      ],
      child: MaterialApp(
        title: 'Vr Learners — Multi-Tenant Learning Platform',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const _AppShell(),
      ),
    );
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell();

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        _syncSession(Supabase.instance.client.auth.currentSession);
        _authSub =
            Supabase.instance.client.auth.onAuthStateChange.listen((data) {
          if (data.event == AuthChangeEvent.signedIn ||
              data.event == AuthChangeEvent.initialSession) {
            _syncSession(data.session);
          } else if (data.event == AuthChangeEvent.signedOut) {
            if (mounted) {
              context.read<NavigationStore>().setView(AppView.landing);
            }
          }
        });
      } catch (_) {
        // Supabase is not initialized in isolated widget tests.
      }
    });
  }

  void _syncSession(Session? session) {
    if (!mounted || session == null) return;
    final navigation = context.read<NavigationStore>();
    final roleName = session.user.appMetadata['user_role'] as String?;

    switch (roleName) {
      case 'super_admin':
        navigation.setRole(RoleKey.superAdmin);
        break;
      case 'master_admin':
      case 'admin':
        navigation.setRole(RoleKey.masterAdmin);
        break;
      case 'teacher':
        navigation.setRole(RoleKey.coordinator);
        break;
      case 'student':
      default:
        navigation.setRole(RoleKey.student);
        break;
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final navigation = context.watch<NavigationStore>();
    final enrollments = context.watch<EnrollmentStore>();
    final session = context.watch<CourseSessionStore>();

    Widget body;
    switch (navigation.currentView) {
      case AppView.landing:
        body = LandingScreen(app: navigation, app2: session);
        break;
  case AppView.studentDashboard:
    body = StudentDashboard(navigation: navigation, enrollments: enrollments,session: session,);
    break;
  case AppView.superAdmin:
    body = SuperAdminScreen(app: navigation);
    break;
  case AppView.masterAdmin:
    body = MasterAdminScreen(app: navigation);
    break;
  case AppView.coordinator:
    body = CoordinatorScreen(app: navigation);
    break;
}

    return Stack(
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: KeyedSubtree(
            key: ValueKey(navigation.currentView),
            child: body,
          ),
        ),
        if (session.checkoutCourseId != null)
          Positioned.fill(
            child: Material(
              color: Colors.black.withAlpha(120),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 560,
                    maxHeight: MediaQuery.of(context).size.height * 0.85,
                  ),
                  child: SingleChildScrollView(
                    child: CheckoutSheet(
                      courseId: session.checkoutCourseId!,
                      app: navigation,
                      app2: session,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (navigation.showLogin)
          Positioned.fill(
            child: Container(
              color: Colors.black.withAlpha(120),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: LoginSheet(
                  app: navigation,
                  onClose: navigation.hideLogin,
                ),
              ),
            ),
          ),
      ],
    );
  }
}