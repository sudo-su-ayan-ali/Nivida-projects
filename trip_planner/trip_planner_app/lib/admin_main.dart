import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/localization/generated/app_localizations.dart';
import 'app/localization/locale_provider.dart';
import 'app/theme/app_theme.dart';
import 'features/admin/presentation/screens/admin_panel_screen.dart';
import 'features/auth/domain/models/auth_state.dart';
import 'features/auth/presentation/controllers/auth_controller.dart';
import 'features/auth/presentation/screens/google_login_screen.dart';

/// Dedicated standalone Web entrypoint for the Bharat Yatra Admin Web Panel.
/// Launch with: `flutter run -t lib/admin_main.dart -d chrome`
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://yiqmlpzmkujjytomxkme.supabase.co',
  );
  const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InlpcW1scHpta3Vqanl0b214a21lIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTM2ODQ2MTAsImV4cCI6MjEwOTI2MDYxMH0.WknjnnqvJAx99_tudQCXXYFRVZymyxXLSP-I_79r_2I',
  );

  if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        anonKey: supabaseAnonKey,
      );
    } catch (error) {
      debugPrint('Supabase initialization failed: $error');
    }
  }

  runApp(const ProviderScope(child: BharatYatraAdminWebApp()));
}

class BharatYatraAdminWebApp extends ConsumerWidget {
  const BharatYatraAdminWebApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final authState = ref.watch(authControllerProvider);

    return MaterialApp(
      title: 'Bharat Yatra • Admin Operations Portal',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: switch (authState) {
        AuthLoading(:final message) => Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  if (message.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(message),
                  ],
                ],
              ),
            ),
          ),
        AuthAuthenticated() || AuthNeedsProfileCompletion() =>
          const AdminPanelScreen(),
        _ => const GoogleLoginScreen(),
      },
    );
  }
}
