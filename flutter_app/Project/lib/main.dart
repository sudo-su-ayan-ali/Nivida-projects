import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/services/realtime_sync_service.dart';
import 'package:shikshahub/state/course_sesssion_store.dart';
import 'package:shikshahub/state/enrollment_state.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'screens/Register screen/login_sheet.dart';
import 'package:shikshahub/screens/landing/checkout_sheet.dart';
import 'package:shikshahub/screens/super_admin/super_admin_screen.dart';
import 'package:shikshahub/screens/master_admin/master_admin_screen .dart';
import 'screens/student/student_dashboard.dart';
import 'package:shikshahub/screens/landing/landing_screen.dart';
import 'package:shikshahub/screens/admin/admin_screen.dart';
import 'package:shikshahub/screens/coordinator/coordinator_screen.dart';



import 'theme/app_theme.dart';

final GlobalKey<ScaffoldMessengerState> _rootMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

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
        ChangeNotifierProvider(create: (_) => RealtimeSyncService()),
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
        scaffoldMessengerKey: _rootMessengerKey,
        debugShowCheckedModeBanner: false,
        scrollBehavior: const _AppScrollBehavior(),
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
        final enrollments = context.read<EnrollmentStore>();
        context
            .read<RealtimeSyncService>()
            .start(onEnrollmentChange: enrollments.refreshEnrollments);
        PersistenceRepository().syncPlatformCourses();
        _syncSession(Supabase.instance.client.auth.currentSession);
        _authSub =
            Supabase.instance.client.auth.onAuthStateChange.listen(
          (data) {
            if (data.event == AuthChangeEvent.signedIn ||
                data.event == AuthChangeEvent.initialSession) {
              _syncSession(data.session);
            } else if (data.event == AuthChangeEvent.signedOut) {
              if (mounted) {
                context.read<CourseSessionStore>().closeCoursePlayer();
                context.read<NavigationStore>().setView(AppView.landing);
              }
            }
          },
          onError: (Object error) {
            final msg = error is AuthException
                ? error.message
                : 'Sign-in redirect failed. Please try signing in again.';
            _rootMessengerKey.currentState
              ?..clearSnackBars()
              ..showSnackBar(
                SnackBar(
                  content: Text(msg),
                  behavior: SnackBarBehavior.floating,
                ),
              );
          },
        );
      } catch (_) {
        // Supabase is not initialized in isolated widget tests.
      }
    });
  }

  Future<void> _syncSession(Session? session) async {
    if (!mounted || session == null) return;
    final navigation = context.read<NavigationStore>();
    final enrollments = context.read<EnrollmentStore>();
    enrollments.refreshEnrollments();

    // 1. Check top-level JWT claims (from custom_access_token_hook) and appMetadata
    String? roleName = _extractRoleFromJwt(session.accessToken) ??
        (session.user.appMetadata['user_role'] as String?);

    // 2. Fallback to public.users table lookup if claim is absent
    if (roleName == null) {
      try {
        final profile = await Supabase.instance.client
            .from('users')
            .select('roles!inner(name)')
            .eq('id', session.user.id)
            .maybeSingle();
        roleName = (profile?['roles'] as Map<String, dynamic>?)?['name']
            as String?;
      } catch (_) {}
    }

    if (!mounted) return;
    navigation.hideLogin();

    switch (roleName) {
      case 'super_admin':
        navigation.setRole(RoleKey.superAdmin);
        break;
      case 'master_admin':
        navigation.setRole(RoleKey.masterAdmin);
        break;
      case 'admin':
        navigation.setRole(RoleKey.admin);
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

  String? _extractRoleFromJwt(String jwt) {
    try {
      final parts = jwt.split('.');
      if (parts.length != 3) return null;
      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final claims = jsonDecode(payload) as Map<String, dynamic>;
      return claims['user_role'] as String?;
    } catch (_) {
      return null;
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
  case AppView.admin:
    body = AdminScreen(app: navigation);
    break;
  case AppView.coordinator:
    body = CoordinatorScreen(app: navigation);
    break;
}

    return Stack(
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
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

class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
        PointerDeviceKind.unknown,
      };
}